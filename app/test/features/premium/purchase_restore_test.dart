import 'dart:async';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/premium/data/purchase_restore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

AuthState login() {
  final key = Object();
  return AuthState.authenticated(
    const AppUser(
      id: 'self',
      displayName: 'Test',
      accountType: AccountType.user,
      isEmailConfirmed: true,
    ),
    sessionKey: key,
    registration: RegistrationStatus.accepted,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('citymate/purchases');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late AuthState user;
  late PurchaseRestore repo;
  late List<Map<String, dynamic>> requests;
  late Future<List<String>> Function() query;
  late String status;
  late bool configured;
  var reads = 0;
  setUp(() {
    user = login();
    requests = [];
    status = 'restored';
    configured = true;
    reads = 0;
    query = () async => ['proof-00000001', 'proof-00000001'];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'restore');
      expect(call.arguments, {
        'products': ['monthly'],
      });
      reads++;
      return query();
    });
    repo = PurchaseRestore(
      current: () => user,
      invoke: (session, body) async {
        expect(session, same(user));
        requests.add(body);
        return body.containsKey('proofs')
            ? {'result': status}
            : configured
            ? {
                'result': 'ready',
                'products': ['monthly'],
              }
            : {'result': 'unconfigured'};
      },
    );
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test(
    'reads products first, only submits unique owned proofs on explicit action',
    () async {
      final offer = await repo.offer(user);
      expect(reads, 0);
      expect(await repo.restore(user, offer!), RestoreResult.restored);
      expect(reads, 1);
      expect(requests, [
        {'store': 'google'},
        {
          'store': 'google',
          'proofs': ['proof-00000001'],
        },
      ]);
    },
  );
  test('guest and unconfigured store cannot request a purchase', () async {
    expect(await repo.offer(const AuthState.guest()), isNull);
    expect(requests, isEmpty);
    configured = false;
    expect(await repo.offer(user), isNull);
    expect(reads, 0);
  });
  test(
    'missing purchases, cancel, pending and errors never reach the verifier',
    () async {
      final offer = (await repo.offer(user))!;
      query = () async => [];
      expect(await repo.restore(user, offer), RestoreResult.notFound);
      for (final code in [
        'cancelled',
        'pending',
        'unsupported',
        'unavailable',
      ]) {
        query = () async => throw PlatformException(code: code);
        expect((await repo.restore(user, offer)).name, code);
      }
      expect(requests, hasLength(1));
    },
  );
  test('a second tap, stale offer and new login discard the result', () async {
    final before = user;
    final offer = (await repo.offer(user))!;
    final result = Completer<List<String>>();
    query = () => result.future;
    final first = repo.restore(user, offer);
    expect(await repo.restore(user, offer), RestoreResult.busy);
    user = login();
    result.complete(['proof-00000001']);
    expect(await first, RestoreResult.changed);
    expect(await repo.restore(user, offer), RestoreResult.changed);
    expect(await repo.restore(before, offer), RestoreResult.changed);
    expect(requests, hasLength(1));
  });
  test('server decides the result and unknown outcomes fail closed', () async {
    final offer = (await repo.offer(user))!;
    for (final code in [
      'expired',
      'revoked',
      'mismatch',
      'limited',
      'denied',
    ]) {
      status = code;
      expect((await repo.restore(user, offer)).name, code);
    }
    status = 'active';
    expect(await repo.restore(user, offer), RestoreResult.unavailable);
  });
}
