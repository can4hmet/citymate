import 'dart:convert';
import 'dart:io';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/settings/data/issue_report.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  const text = 'Haritayı açtığımda\nyazılar kayboluyor.';
  const receipt = 'CM-03A941123DEE';
  const user = AppUser(
    id: 'owner',
    displayName: 'Deniz',
    accountType: AccountType.user,
    isEmailConfirmed: true,
  );
  AuthState member() {
    final session = Object();
    return AuthState.authenticated(
      user,
      sessionKey: session,
      registration: RegistrationStatus.accepted,
    );
  }

  test('description limits count code points and normalize line breaks', () {
    for (final input in [
      null,
      '  ',
      '     123456789   ',
      '\u200B' * 20,
      'abc\u0000' * 10,
      '🗺' * 2001,
    ]) {
      expect(IssueReport.validate(input), isNotNull);
    }
    expect(IssueReport.validate('🗺' * 2000), isNull);
    expect(IssueReport.validate('ü' * 10), isNull);
    expect(
      IssueReport(
        topic: IssueTopic.map,
        description: ' $text  '.replaceAll('\n', '\r\n'),
      ).description,
      text,
    );
  });

  group('Supabase issue reporting', () {
    late HttpServer server;
    late sb.SupabaseClient client;
    late AuthState active;
    late IssueReporter repo;
    late IssueReport report;
    late List<Map<String, dynamic>> calls;
    late Object response;
    late int status;
    void Function()? beforeReply;
    Future<void> login() async {
      active = member();
      await client.auth.setInitialSession(
        jsonEncode({
          'access_token': 'active',
          'refresh_token': 'refresh',
          'token_type': 'bearer',
          'user': {'id': user.id},
        }),
      );
    }

    setUp(() async {
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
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
      active = const AuthState.guest();
      report = IssueReport(topic: IssueTopic.map, description: text);
      repo = IssueReporter.supabase(client, () => active);
      calls = [];
      beforeReply = null;
      status = 200;
      response = {'receipt': receipt};
      server.listen((request) async {
        expect(request.uri.path, '/rest/v1/rpc/submit_issue_report');
        expect(request.method, 'POST');
        expect(request.uri.hasQuery, isFalse);
        calls.add(
          jsonDecode(await utf8.decoder.bind(request).join())
              as Map<String, dynamic>,
        );
        beforeReply?.call();
        request.response
          ..statusCode = status
          ..headers.contentType = ContentType.json
          ..write(jsonEncode(response));
        await request.response.close();
      });
    });
    test('guest retries send only the same request and no identity', () async {
      expect(await repo.submit(active, report), receipt);
      expect(await repo.submit(active, report), receipt);
      expect(calls.first, {
        'p_request_id': report.requestId,
        'p_topic': 'map',
        'p_description': text,
        'p_expected_user_id': null,
      });
      expect(calls.last, calls.first);
      expect(
        IssueReport(topic: IssueTopic.map, description: text).requestId,
        isNot(report.requestId),
      );
    });
    test('member session is bound before and after the write', () async {
      await login();
      expect(await repo.submit(active, report), receipt);
      expect(calls.single['p_expected_user_id'], user.id);
      beforeReply = () => active = member();
      await expectLater(
        repo.submit(active, report),
        throwsA(ReportFailure.session),
      );
      active = const AuthState.guest();
      await expectLater(
        repo.submit(active, report),
        throwsA(ReportFailure.session),
      );
      expect(calls, hasLength(2));
    });
    test('invalid text and incomplete sessions never send', () async {
      await expectLater(
        repo.submit(
          active,
          IssueReport(topic: IssueTopic.other, description: '  '),
        ),
        throwsA(ReportFailure.invalid),
      );
      active = member();
      await expectLater(
        repo.submit(active, report),
        throwsA(ReportFailure.session),
      );
      await login();
      for (final state in [
        const AuthState.unknown(),
        const AuthState.authenticated(user),
        const AuthState.authenticated(
          user,
          requiresSecondFactor: true,
          registration: RegistrationStatus.accepted,
        ),
        const AuthState.authenticated(
          user,
          requiresPasswordReset: true,
          registration: RegistrationStatus.accepted,
        ),
      ]) {
        active = state;
        await expectLater(
          repo.submit(active, report),
          throwsA(ReportFailure.session),
        );
      }
      expect(calls, isEmpty);
    });
    test('never present an invalid receipt or server error text', () async {
      for (final value in [
        <String, dynamic>{},
        {'receipt': 'server details'},
        {'receipt': '$receipt\n'},
        {'receipt': 42},
      ]) {
        response = value;
        await expectLater(
          repo.submit(active, report),
          throwsA(ReportFailure.unavailable),
        );
      }
      for (final entry in {
        'PT429': ReportFailure.limited,
        '42501': ReportFailure.session,
        '23505': ReportFailure.conflict,
        '22023': ReportFailure.invalid,
        'PGRST202': ReportFailure.unavailable,
      }.entries) {
        response = {'message': 'private', 'code': entry.key};
        status = entry.key == 'PT429' ? 429 : 400;
        await expectLater(repo.submit(active, report), throwsA(entry.value));
      }
    });
    test('no network never gives success', () async {
      await server.close(force: true);
      await expectLater(
        repo.submit(active, report),
        throwsA(ReportFailure.offline),
      );
    });
  });
}
