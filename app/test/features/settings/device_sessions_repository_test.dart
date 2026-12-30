import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/device_sessions_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  const user = AppUser(
    id: 'owner',
    displayName: 'Deniz',
    accountType: AccountType.user,
    isEmailConfirmed: true,
    email: 'deniz@example.com',
  );
  AuthState accepted() {
    final key = Object();
    return AuthState.authenticated(
      user,
      sessionKey: key,
      registration: RegistrationStatus.accepted,
    );
  }

  late AuthState active;
  late sb.SupabaseClient client;
  late DeviceSessionsRepository repo;
  late List<Map<String, Object?>> rows;
  late List<int> offsets;
  late List<String?> scopes;
  late int status;
  late Completer<void>? hold;
  late Completer<void> reading;
  const current = <String, Object?>{
    'is_current': true,
    'started_at': '2026-12-30T12:12:00+03:00',
    'refreshed_at': null,
    'platform': null,
  };
  final other = <String, Object?>{
    ...current,
    'is_current': false,
    'refreshed_at': '2026-12-30T09:14:00Z',
    'platform': 'ios',
  };

  setUp(() async {
    active = accepted();
    rows = [current, other];
    offsets = [];
    scopes = [];
    status = 200;
    hold = null;
    reading = Completer<void>();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    client = sb.SupabaseClient(
      'http://127.0.0.1:${server.port}',
      'test',
      authOptions: const sb.AuthClientOptions(
        authFlowType: sb.AuthFlowType.implicit,
        autoRefreshToken: false,
      ),
    );
    addTearDown(client.dispose);
    await client.auth.setInitialSession(
      jsonEncode({
        'access_token': 'active',
        'refresh_token': 'refresh',
        'token_type': 'bearer',
        'user': {'id': user.id, 'email': user.email},
      }),
    );
    repo = SupabaseDeviceSessionsRepository(client, () => active);
    server.listen((req) async {
      final response = req.response..headers.contentType = ContentType.json;
      if (req.uri.path == '/auth/v1/logout') {
        scopes.add(req.uri.queryParameters['scope']);
        if (status == 200) {
          rows = [current];
          response.statusCode = 204;
        } else {
          response
            ..statusCode = status
            ..write(jsonEncode({'message': 'denied'}));
        }
      } else if (req.uri.path == '/rest/v1/rpc/list_own_sessions') {
        final body =
            jsonDecode(await utf8.decoder.bind(req).join())
                as Map<String, dynamic>;
        expect(body.keys, ['p_offset']);
        final offset = body['p_offset'] as int;
        offsets.add(offset);
        if (!reading.isCompleted) reading.complete();
        await hold?.future;
        response.write(jsonEncode(rows.skip(offset).take(21).toList()));
      } else {
        response.statusCode = 404;
      }
      await response.close();
    });
  });
  test(
    'uses only offset and limits each device page to twenty items',
    () async {
      rows.addAll(List.filled(20, other));
      final page = await repo.read(active.sessionKey);
      expect(page.sessions, hasLength(20));
      expect(page.hasMore, isTrue);
      expect(page.sessions.first.startedAt, DateTime.utc(2026, 12, 30, 9, 12));
      expect(page.sessions.last.platform, 'ios');
      expect(page.sessions.last.refreshedAt, DateTime.utc(2026, 12, 30, 9, 14));
      final next = await repo.read(active.sessionKey, offset: 20);
      expect(next.hasMore, isFalse);
      expect(next.sessions, hasLength(2));
      expect(offsets, [0, 20]);
    },
  );
  test(
    'others logout keeps the current login and rechecks server state',
    () async {
      final page = await repo.signOutOthers(active.sessionKey);
      expect(page.sessions.single.isCurrent, isTrue);
      expect(scopes, ['others']);
      expect(offsets, [0, 0]);
      expect(client.auth.currentUser?.id, user.id);
    },
  );
  test(
    'never claim success when Auth silently ignores a rejected logout',
    () async {
      status = 403;
      await expectLater(
        repo.signOutOthers(active.sessionKey),
        throwsA(DeviceSessionFailure.unconfirmed),
      );
      expect(scopes, ['others']);
      expect(offsets, [0, 0]);
    },
  );
  test(
    'same account re-login cancels the old confirmation before sign out',
    () async {
      hold = Completer<void>();
      final key = active.sessionKey;
      final request = repo.signOutOthers(key);
      await reading.future;
      await expectLater(
        repo.signOutOthers(key),
        throwsA(DeviceSessionFailure.busy),
      );
      active = accepted();
      hold!.complete();
      await expectLater(request, throwsA(DeviceSessionFailure.denied));
      expect(scopes, isEmpty);
    },
  );
  test('guest, consent and recovery cannot access the list', () async {
    for (final state in [
      const AuthState.guest(),
      const AuthState.authenticated(
        user,
        registration: RegistrationStatus.required,
      ),
      const AuthState.authenticated(
        user,
        registration: RegistrationStatus.accepted,
        requiresPasswordReset: true,
      ),
    ]) {
      active = state;
      await expectLater(
        repo.read(active.sessionKey),
        throwsA(DeviceSessionFailure.denied),
      );
    }
    expect(offsets, isEmpty);
  });
  test(
    'an absent current row, duplicate current row or unknown label fails closed',
    () async {
      for (final data in <List<Map<String, Object?>>>[
        [],
        [other],
        [current, current],
        [
          current,
          {...other, 'platform': 'raw user agent'},
        ],
      ]) {
        rows = data;
        await expectLater(
          repo.signOutOthers(active.sessionKey),
          throwsA(isA<DeviceSessionFailure>()),
        );
      }
      expect(scopes, isEmpty);
    },
  );
}
