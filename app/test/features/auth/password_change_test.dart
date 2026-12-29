import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  const owner = 'one';
  const current = 'Mevcut1!';
  const next = 'Yenisi99!';
  const user = {
    'id': owner,
    'email': 'test@example.com',
    'email_confirmed_at': '2026-12-29T00:00:00Z',
  };
  Map<String, Object> session(String token) => {
    'user': user,
    'token_type': 'bearer',
    'access_token': token,
    'refresh_token': 'refresh-$token',
  };
  late sb.SupabaseClient client;
  late SupabaseAuthRepository repo;
  late List<String> calls;
  late bool reject;
  late bool refuseChange;
  Completer<void>? delay;
  late Completer<void> loggedOut;
  Future<void> login(String key) async {
    await client.auth.setInitialSession(jsonEncode(session(key)));
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() async {
    calls = [];
    reject = refuseChange = false;
    delay = null;
    loggedOut = Completer<void>();
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final url = 'http://127.0.0.1:${server.port}';
    client = sb.SupabaseClient(url, 'test');
    addTearDown(client.dispose);
    repo = SupabaseAuthRepository(client, supabaseUrl: url);
    addTearDown(repo.dispose);
    server.listen((request) async {
      final path = request.uri.path;
      calls.add(path);
      final raw = await utf8.decoder.bind(request).join();
      Object result = user;
      if (path.endsWith('/token')) {
        expect(request.uri.queryParameters['grant_type'], 'password');
        expect(jsonDecode(raw), containsPair('password', current));
        await delay?.future;
        result = session('proof');
        if (reject) {
          request.response.statusCode = 400;
          result = {'msg': 'Rejected', 'error_code': 'invalid_credentials'};
        }
      } else if (path.endsWith('/logout')) {
        expect(request.uri.queryParameters['scope'], 'local');
        expect(request.headers.value('authorization'), 'Bearer proof');
        loggedOut.complete();
        result = {};
      } else if (request.method == 'PUT') {
        expect(path, '/auth/v1/user');
        expect(request.headers.value('authorization'), 'Bearer active');
        expect(jsonDecode(raw), {
          'current_password': current,
          'password': next,
        });
        if (refuseChange) {
          request.response.statusCode = 400;
          result = {
            'msg': 'Rejected',
            'error_code': 'current_password_invalid',
          };
        }
      }
      request.response
        ..headers.contentType = ContentType.json
        ..write(jsonEncode(result));
      await request.response.close();
    });
    await login('active');
  });
  Future<void> change({String password = next, String id = owner}) =>
      repo.changePassword(
        userId: id,
        currentPassword: current,
        newPassword: password,
      );
  test(
    'password proof is isolated, primary session supplies both fields',
    () async {
      await change();
      expect(calls, ['/auth/v1/token', '/auth/v1/logout', '/auth/v1/user']);
      expect(client.auth.currentSession?.accessToken, 'active');
    },
  );
  test('wrong current password never updates Auth', () async {
    reject = true;
    await expectLater(change(), throwsA(isA<InvalidCredentialsFailure>()));
    expect(calls, ['/auth/v1/token']);
  });
  test('server rejection after reauthentication is still an error', () async {
    refuseChange = true;
    await expectLater(change(), throwsA(isA<InvalidCredentialsFailure>()));
    expect(client.auth.currentSession?.accessToken, 'active');
  });
  test('same, weak and another account are rejected locally', () async {
    await expectLater(
      change(password: current),
      throwsA(isA<WeakPasswordFailure>()),
    );
    await expectLater(
      change(password: 'a'),
      throwsA(isA<WeakPasswordFailure>()),
    );
    await expectLater(
      change(id: 'other'),
      throwsA(isA<InvalidCredentialsFailure>()),
    );
    expect(calls, isEmpty);
  });
  test(
    'late successful proof logs out without changing the password',
    () async {
      delay = Completer<void>();
      await expectLater(change(), throwsA(isA<NetworkFailure>()));
      expect(calls, ['/auth/v1/token']);
      delay!.complete();
      await loggedOut.future.timeout(const Duration(seconds: 3));
      expect(calls, ['/auth/v1/token', '/auth/v1/logout']);
      expect(client.auth.currentSession?.accessToken, 'active');
    },
  );
  test(
    'pending proof cannot follow another login with the same user id',
    () async {
      delay = Completer<void>();
      final pending = change();
      await login('again');
      delay!.complete();
      await expectLater(pending, throwsA(isA<InvalidCredentialsFailure>()));
      expect(calls, isNot(contains('/auth/v1/user')));
      expect(client.auth.currentSession?.accessToken, 'again');
    },
  );
}
