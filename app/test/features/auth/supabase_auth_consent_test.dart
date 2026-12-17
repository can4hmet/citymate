import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

// Count when a query starts without relying on network timing.
class _Client extends sb.SupabaseClient {
  _Client(int port) : super('http://127.0.0.1:$port', 'test');

  int queries = 0;

  @override
  sb.SupabaseQueryBuilder from(String table) {
    queries++;
    return super.from(table);
  }

  Future<void> signIn(String id) => auth.setInitialSession(
    '{"access_token":"test","token_type":"bearer","user":{"id":"$id"}}',
  );
}

void main() {
  late HttpServer server;
  late _Client client;
  late SupabaseAuthRepository repository;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    client = _Client(server.port);
    addTearDown(client.dispose);
    repository = SupabaseAuthRepository(client);
    addTearDown(repository.dispose);
  });

  const current = LegalDocuments.currentVersion;
  const accepted = ConsentDecisions(documentVersion: current, accepted: true);

  test(
    'registration rejects unchecked, stale and wrong-account decisions',
    () async {
      await client.signIn('one');
      var writes = 0;
      server.listen((request) async {
        writes++;
        expect(request.uri.path, '/rest/v1/rpc/accept_registration_consents');
        expect(jsonDecode(await utf8.decoder.bind(request).join()), {
          'p_version': current,
          'p_accepted': true,
          'p_expected_user_id': 'one',
        });
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode('accepted'));
        await request.response.close();
      });

      await expectLater(
        repository.acceptRegistration(userId: 'two', decision: accepted),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      await expectLater(
        repository.acceptRegistration(
          userId: 'one',
          decision: const ConsentDecisions(
            documentVersion: current,
            accepted: false,
          ),
        ),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      expect(
        await repository.acceptRegistration(
          userId: 'one',
          decision: const ConsentDecisions(
            documentVersion: 'old',
            accepted: true,
          ),
        ),
        RegistrationStatus.outdated,
      );
      expect(
        await repository.acceptRegistration(userId: 'one', decision: accepted),
        RegistrationStatus.accepted,
      );
      expect(writes, 1);
    },
  );

  test(
    'a delayed positive registration status cannot release another account',
    () async {
      await client.signIn('one');
      final started = Completer<void>();
      final release = Completer<void>();
      server.listen((request) async {
        expect(request.uri.path, '/rest/v1/rpc/registration_consent_status');
        expect(jsonDecode(await utf8.decoder.bind(request).join()), {
          'p_version': current,
        });
        started.complete();
        await release.future;
        request.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode('accepted'));
        await request.response.close();
      });
      final pending = expectLater(
        repository.registrationStatus('one'),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      await started.future;
      await client.signIn('two');
      release.complete();
      await pending;
    },
  );

  test('deletion completion cannot sign out a different session', () async {
    await client.signIn('one');
    final started = Completer<void>();
    final release = Completer<void>();
    server.listen((request) async {
      await request.drain<void>();
      if (request.uri.path.endsWith('/delete_own_account')) {
        started.complete();
        await release.future;
      }
      await request.response.close();
    });
    final deleting = repository.deleteAccount();
    await started.future;
    await client.signIn('two');
    release.complete();
    await deleting;
    expect(client.auth.currentUser?.id, 'two');
  });

  test('marketing consent reads the latest decision by server ID', () async {
    late Uri uri;
    var rows = '[]';
    server.listen((request) async {
      uri = request.uri;
      request.response
        ..headers.contentType = ContentType.json
        ..write(rows);
      await request.response.close();
    });

    expect(await repository.marketingConsentGranted(), isFalse);
    await client.signIn('one');
    expect(await repository.marketingConsentGranted(), isFalse);
    expect(uri.path, '/rest/v1/user_consents');
    final query = uri.queryParameters;
    expect(query['select'], 'granted');
    expect(query['user_id'], 'eq.one');
    expect(query['consent_type'], 'eq.marketing');
    expect(query['order']?.split('.').take(2), ['id', 'desc']);
    expect(query['limit'], '1');

    rows = '[{"granted":true}]';
    expect(await repository.marketingConsentGranted(), isTrue);
    rows = '[{"granted":false}]';
    expect(await repository.marketingConsentGranted(), isFalse);
  });

  Future<void> save({required bool granted}) => repository.setMarketingConsent(
    granted: granted,
    documentVersion: 'v1',
  );

  for (final failFirst in [false, true]) {
    test('a withdrawal and reload wait for a delayed grant '
        '(grant fails: $failFirst)', () async {
      await client.signIn('one');
      final started = Completer<void>();
      final release = Completer<void>();
      final writes = <Object?>[];
      final starts = <int>[];
      server.listen((request) async {
        if (request.method == 'POST') {
          starts.add(client.queries);
          writes.add(jsonDecode(await utf8.decoder.bind(request).join()));
          if (writes.length == 1) {
            started.complete();
            await release.future;
            if (failFirst) {
              request.response
                ..statusCode = HttpStatus.forbidden
                ..write('{"message":"denied","code":"42501"}');
            }
          }
        } else {
          request.response.write('[{"granted":false}]');
        }
        await request.response.close();
      });

      final grant = expectLater(
        save(granted: true),
        failFirst ? throwsA(isA<UnexpectedFailure>()) : completes,
      );
      await started.future;
      final withdrawal = save(granted: false);
      final reload = repository.marketingConsentGranted();
      await Future<void>.delayed(Duration.zero);
      final queriesBeforeRelease = client.queries;
      release.complete();
      await grant;
      await withdrawal;
      expect(await reload, isFalse);
      expect(queriesBeforeRelease, 1);
      expect(starts, [1, 2], reason: 'reload must wait for both writes');
      expect(writes, [
        for (final granted in [true, false])
          {
            'user_id': 'one',
            'consent_type': 'marketing',
            'granted': granted,
            'document_version': 'v1',
          },
      ]);
    });
  }

  test('a queued decision cannot follow a switch of accounts', () async {
    await client.signIn('one');
    final started = Completer<void>();
    final release = Completer<void>();
    server.listen((request) async {
      await request.drain<void>();
      if (!started.isCompleted) started.complete();
      await release.future;
      await request.response.close();
    });

    final first = save(granted: true);
    await started.future;
    final queued = expectLater(
      save(granted: false),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    await client.signIn('two');
    release.complete();
    await first;
    await queued;
    expect(client.queries, 1);
  });
}
