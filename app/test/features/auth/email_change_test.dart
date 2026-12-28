import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  const current = 'old@example.com';
  const target = 'new@example.com';
  const pending = {'email': current, 'new_email': target};
  const done = {'email': target};
  late HttpServer server;
  late sb.SupabaseClient client;
  late SupabaseAuthRepository auth;
  Map<String, Object> user(Map<String, String> data) => {
    'id': 'owner',
    'email_confirmed_at': '2026-12-22T12:00:00Z',
    ...data,
  };
  Map<String, Object> session(String token, Map<String, String> data) => {
    'access_token': token,
    'refresh_token': 'refresh-$token',
    'token_type': 'bearer',
    'user': user(data),
  };
  Future<void> login(String token) async {
    await client.auth.setInitialSession(
      jsonEncode(session(token, {'email': current})),
    );
    await Future<void>.delayed(Duration.zero);
  }

  Future<void> reply(HttpRequest request, Object body) async {
    request.response
      ..headers.contentType = ContentType.json
      ..write(jsonEncode(body));
    await request.response.close();
  }

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    client = sb.SupabaseClient('http://127.0.0.1:${server.port}', 'test');
    addTearDown(client.dispose);
    auth = SupabaseAuthRepository(
      client,
      supabaseUrl: 'http://127.0.0.1:${server.port}',
    );
    addTearDown(auth.dispose);
    await login('first');
  });
  test(
    'only Auth receives the address; partial confirmation keeps the old session until refresh',
    () async {
      final methods = <String>[];
      var complete = false;
      server.listen((request) async {
        final body = await utf8.decoder.bind(request).join();
        methods.add(request.method);
        if (request.method == 'POST') {
          expect(request.uri.path, '/auth/v1/token');
          expect(request.uri.queryParameters['grant_type'], 'refresh_token');
          await reply(request, session('renewed', done));
        } else {
          expect(request.uri.path, '/auth/v1/user');
          expect(request.uri.queryParameters, isEmpty);
          if (request.method == 'PUT') {
            expect(jsonDecode(body), {'email': target});
          }
          await reply(request, user(complete ? done : pending));
        }
      });
      final oldKey = auth.currentState.sessionKey;
      await expectLater(
        auth.requestEmailChange(userId: 'other', email: target),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      final change = await auth.requestEmailChange(
        userId: 'owner',
        email: ' New@example.com ',
      );
      expect(change.current, current);
      expect(change.pending, target);
      expect(change.toString(), isNot(contains('@')));
      expect((await auth.readEmailChange('owner')).pending, target);
      expect(auth.currentState.user!.email, current);
      complete = true;
      final changed = await auth.readEmailChange('owner');
      await Future<void>.delayed(Duration.zero);
      expect(changed.current, target);
      expect(changed.pending, isNull);
      expect(auth.currentState.user!.email, target);
      expect(auth.currentState.sessionKey, same(oldKey));
      expect(methods, ['PUT', 'GET', 'GET', 'POST']);
    },
  );

  test(
    'overlapping mutations are refused until updateUser actually settles',
    () async {
      final received = Completer<HttpRequest>();
      server.listen(received.complete);
      final writing = auth.requestEmailChange(userId: 'owner', email: target);
      final request = await received.future;
      await expectLater(
        auth.signInWithEmail(email: current, password: 'test'),
        throwsA(isA<RateLimitedFailure>()),
      );
      await expectLater(
        auth.requestEmailChange(userId: 'owner', email: target),
        throwsA(isA<RateLimitedFailure>()),
      );
      await reply(request, user({'email': current}));
      await expectLater(writing, throwsA(isA<AuthFailure>()));
    },
  );

  for (final refresh in [false, true]) {
    test(
      'new login even with same id invalidates late ${refresh ? 'refresh' : 'user read'}',
      () async {
        final received = Completer<HttpRequest>();
        server.listen((request) async {
          if (refresh && request.method == 'GET') {
            await reply(request, user(done));
          } else {
            received.complete(request);
          }
        });
        final reading = auth.readEmailChange('owner');
        final request = await received.future;
        await login('next');
        await reply(
          request,
          refresh ? session('discarded', done) : user(pending),
        );
        await expectLater(reading, throwsA(isA<AuthFailure>()));
        expect(client.auth.currentSession!.accessToken, 'next');
      },
    );
  }

  const change = EmailChange(current: current, pending: target);
  Future<EmailChange> verify(String email, String code) =>
      auth.verifyEmailChange(
        userId: 'owner',
        expected: change,
        email: email,
        code: code,
      );

  for (final (newFirst, logoutFails) in [
    (false, false),
    (true, false),
    (true, true),
  ]) {
    test(
      'two email OTPs, new first: $newFirst, cleanup fails: $logoutFails, '
      'keep original session identity',
      () async {
        final key = auth.currentState.sessionKey;
        final recipients = newFirst ? [target, current] : [current, target];
        var verified = 0;
        var cleanup = 0;
        server.listen((request) async {
          final body = await utf8.decoder.bind(request).join();
          switch (request.uri.path) {
            case '/auth/v1/user':
              expect(request.headers.value('authorization'), 'Bearer first');
              await reply(request, user(pending));
            case '/auth/v1/verify':
              expect(request.method, 'POST');
              expect(request.uri.query, isEmpty);
              expect(request.headers.value('apikey'), 'test');
              expect(
                request.headers.value('authorization'),
                isNot('Bearer first'),
              );
              final data = jsonDecode(body) as Map;
              expect(data['email'], recipients[verified]);
              expect(data['type'], 'email_change');
              expect(data['token'], verified == 0 ? '012345' : '654321');
              expect(data.containsKey('token_hash'), isFalse);
              ++verified;
              await reply(
                request,
                verified == 1
                    ? <String, Object>{'msg': 'first'}
                    : session('temporary', done),
              );
            case '/auth/v1/logout':
              expect(
                request.headers.value('authorization'),
                'Bearer temporary',
              );
              expect(request.uri.queryParameters['scope'], 'local');
              cleanup++;
              if (logoutFails) request.response.statusCode = 503;
              await reply(request, {});
            case '/auth/v1/token':
              expect(
                jsonDecode(body),
                containsPair('refresh_token', 'refresh-first'),
              );
              await reply(request, session('active', done));
            default:
              fail('Unexpected endpoint');
          }
        });
        final first = await verify(recipients[0], '012345');
        expect(first.pending, target);
        expect(client.auth.currentSession!.accessToken, 'first');
        expect(cleanup, 0);
        final second = await verify(recipients[1], '654321');
        await Future<void>.delayed(Duration.zero);
        expect(second.pending, isNull);
        expect(second.current, target);
        expect(client.auth.currentSession!.accessToken, 'active');
        expect(auth.currentState.sessionKey, same(key));
        expect(verified, 2);
        expect(cleanup, 1);
      },
    );
  }
  test('rejects invalid inputs, changed targets and wrong codes', () async {
    var reads = 0;
    var attempts = 0;
    server.listen((request) async {
      if (request.method == 'GET') {
        reads++;
        await reply(
          request,
          user(
            reads == 1
                ? {...pending, 'new_email': 'other@example.com'}
                : pending,
          ),
        );
      } else {
        attempts++;
        request.response.statusCode = 403;
        await reply(request, {
          'error_code': 'otp_expired',
          'msg': 'Token has expired or is invalid',
        });
      }
    });
    await expectLater(
      verify(current, '12x456'),
      throwsA(isA<InvalidCodeFailure>()),
    );
    await expectLater(
      verify('unrelated@example.com', '123456'),
      throwsA(isA<AuthFailure>()),
    );
    expect(reads, 0);
    await expectLater(verify(current, '123456'), throwsA(isA<AuthFailure>()));
    expect(attempts, 0);
    await expectLater(
      verify(target, '123456'),
      throwsA(isA<InvalidCodeFailure>()),
    );
    expect(attempts, 1);
    expect(client.auth.currentSession!.accessToken, 'first');
  });

  for (final relogin in [false, true]) {
    test(
      'rejects a different or outdated session, new login: $relogin',
      () async {
        final received = Completer<HttpRequest>();
        var cleanup = false;
        server.listen((request) async {
          if (request.method == 'GET') {
            await reply(request, user(pending));
          } else if (request.uri.path.endsWith('/logout')) {
            cleanup = true;
            await reply(request, {});
          } else {
            received.complete(request);
          }
        });
        final writing = verify(current, '123456');
        final request = await received.future;
        if (relogin) await login('next');
        await reply(
          request,
          session('discarded', {...done, if (!relogin) 'id': 'stranger'}),
        );
        await expectLater(writing, throwsA(isA<AuthFailure>()));
        expect(
          client.auth.currentSession!.accessToken,
          relogin ? 'next' : 'first',
        );
        expect(cleanup, isTrue);
      },
    );
  }
}
