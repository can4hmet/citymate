import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/linked_accounts_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _Memory implements sb.GotrueAsyncStorage {
  final _data = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => _data[key];
  @override
  Future<void> setItem({required String key, required String value}) async {
    _data[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _data.remove(key);
  }
}

void main() {
  const user = AppUser(
    id: 'owner',
    displayName: 'Deniz',
    accountType: AccountType.user,
    isEmailConfirmed: true,
    email: 'deniz@example.com',
  );
  AuthState authenticated(Object key) => AuthState.authenticated(
    user,
    sessionKey: key,
    registration: RegistrationStatus.accepted,
  );
  late AuthState active;
  late sb.SupabaseClient client;
  late SupabaseLinkedAccountsRepository repo;
  late List<String> identities;
  late Set<String> enabled;
  late List<String> deleted;
  late List<Uri> opened;
  late String? error;
  late String? location;
  late String owner;
  late bool confirmed;
  late Completer<void>? hold;
  late Completer<void> authorizing;
  Map<String, Object> profile() => {
    'id': owner,
    'email': user.email!,
    if (confirmed) 'email_confirmed_at': '2026-12-29T00:00:00Z',
    'identities': [
      for (final provider in identities)
        {
          'id': 'subject-$provider',
          'identity_id': 'method-$provider',
          'provider': provider,
          'user_id': owner,
          'identity_data': {'email': user.email},
        },
    ],
  };
  setUp(() async {
    active = authenticated(Object());
    enabled = {'email', 'google', 'apple'};
    identities = ['email'];
    deleted = [];
    opened = [];
    hold = null;
    error = location = null;
    confirmed = true;
    owner = user.id;
    authorizing = Completer<void>();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final url = 'http://127.0.0.1:${server.port}';
    client = sb.SupabaseClient(
      url,
      'test',
      authOptions: sb.AuthClientOptions(
        pkceAsyncStorage: _Memory(),
        autoRefreshToken: false,
      ),
    );
    addTearDown(client.dispose);
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'active',
        'token_type': 'bearer',
        'refresh_token': 'refresh',
        'user': profile(),
      }),
    );
    repo = SupabaseLinkedAccountsRepository(
      client,
      url,
      () => active,
      openBrowser: (uri) async {
        opened.add(uri);
        return true;
      },
    );
    server.listen((req) async {
      final path = req.uri.path;
      Object response;
      if (path == '/auth/v1/settings') {
        expect(req.headers.value('authorization'), isNull);
        response = {
          'external': {for (final p in enabled) p: true},
        };
      } else {
        expect(req.headers.value('authorization'), 'Bearer active');
        if (path == '/auth/v1/user') {
          response = profile();
        } else if (path == '/auth/v1/user/identities/authorize') {
          final params = req.uri.queryParameters;
          expect(
            params['redirect_to'],
            SupabaseLinkedAccountsRepository.callback,
          );
          expect(params['code_challenge_method'], 's256');
          expect(params['skip_http_redirect'], 'true');
          final host = params['provider'] == 'google'
              ? 'accounts.google.com'
              : 'appleid.apple.com';
          if (!authorizing.isCompleted) authorizing.complete();
          await hold?.future;
          response = {'url': location ?? 'https://$host/authorize'};
        } else {
          expect(req.method, 'DELETE');
          deleted.add(path);
          response = {};
        }
        if (error != null && path != '/auth/v1/user') {
          req.response.statusCode = 400;
          response = {'error_code': error, 'msg': 'denied'};
        }
      }
      req.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(response));
      await req.response.close();
    });
  });
  test('both providers use PKCE and never install a browser session', () async {
    for (final provider in SocialProvider.values) {
      await repo.link(user.id, provider);
    }
    expect(opened.map((x) => x.host), [
      'accounts.google.com',
      'appleid.apple.com',
    ]);
    expect(client.auth.currentSession?.accessToken, 'active');
    expect((await repo.read(user.id)).any((m) => m.linked), isFalse);
    identities.add('google');
    final google = (await repo.read(user.id)).first;
    expect(google.linked, isTrue);
    expect(google.canUnlink, isTrue);
    await repo.unlink(user.id, google);
    expect(deleted, ['/auth/v1/user/identities/method-google']);
  });
  test('missing and disabled providers do not launch a browser', () async {
    enabled.remove('apple');
    await expectLater(
      repo.link(user.id, SocialProvider.apple),
      throwsA(AccountLinkFailure.disabled),
    );
    error = 'manual_linking_disabled';
    await expectLater(
      repo.link(user.id, SocialProvider.google),
      throwsA(AccountLinkFailure.disabled),
    );
    error = 'identity_already_exists';
    await expectLater(
      repo.link(user.id, SocialProvider.google),
      throwsA(AccountLinkFailure.conflict),
    );
    expect(opened, isEmpty);
  });
  test('rejects a browser address outside the selected provider', () async {
    location = 'https://example.org/connect';
    await expectLater(
      repo.link(user.id, SocialProvider.google),
      throwsA(AccountLinkFailure.unavailable),
    );
    expect(opened, isEmpty);
  });
  test('another sign-in invalidates a pending browser hand-off', () async {
    hold = Completer<void>();
    final linking = repo.link(user.id, SocialProvider.google);
    await authorizing.future;
    await expectLater(
      repo.link(user.id, SocialProvider.apple),
      throwsA(AccountLinkFailure.limited),
    );
    active = authenticated(Object());
    hold!.complete();
    await expectLater(linking, throwsA(AccountLinkFailure.denied));
    expect(opened, isEmpty);
  });
  test('server owner and exact identity must match the confirmation', () async {
    identities.add('google');
    final stale = (await repo.read(user.id)).first;
    identities.remove('google');
    await expectLater(
      repo.unlink(user.id, stale),
      throwsA(AccountLinkFailure.conflict),
    );
    owner = 'other';
    await expectLater(repo.read(user.id), throwsA(AccountLinkFailure.denied));
    expect(deleted, isEmpty);
  });
  test(
    'last usable login is protected even when the stale row allowed removal',
    () async {
      identities.add('google');
      final stale = (await repo.read(user.id)).first;
      confirmed = false;
      await expectLater(
        repo.unlink(user.id, stale),
        throwsA(AccountLinkFailure.protected),
      );
      confirmed = true;
      enabled.remove('email');
      await expectLater(
        repo.unlink(user.id, stale),
        throwsA(AccountLinkFailure.protected),
      );
      identities = ['google'];
      expect((await repo.read(user.id)).first.canUnlink, isFalse);
      identities.add('apple');
      expect((await repo.read(user.id)).first.canUnlink, isTrue);
      enabled.remove('apple');
      await expectLater(
        repo.unlink(user.id, stale),
        throwsA(AccountLinkFailure.protected),
      );
      expect(deleted, isEmpty);
    },
  );
  test('server can still refuse a concurrent change', () async {
    identities.add('apple');
    error = 'single_identity_not_deletable';
    final apple = (await repo.read(user.id)).last;
    await expectLater(
      repo.unlink(user.id, apple),
      throwsA(AccountLinkFailure.protected),
    );
  });
}
