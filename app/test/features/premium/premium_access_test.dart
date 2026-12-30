import 'dart:async';

import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/premium/application/premium_access_provider.dart';
import 'package:citymate/features/premium/data/premium_repository.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Auth extends AuthController {
  @override
  AuthState build() => const AuthState.guest();

  void login({bool mfa = false}) {
    state = AuthState.authenticated(
      const AppUser(
        id: 'self',
        displayName: 'Test',
        accountType: AccountType.user,
        isEmailConfirmed: true,
      ),
      sessionKey: Object(),
      registration: RegistrationStatus.accepted,
      requiresSecondFactor: mfa,
    );
  }
}

const start = '2031-12-30T23:59:55Z';
const end = '2031-12-31T00:00:00Z';
Map<String, dynamic> sample(String status, String checked) => {
  'status': status,
  'checked_at': checked,
  'starts_at': status == 'free' ? null : start,
  'expires_at': status == 'free' ? null : end,
  'revoked_at': status == 'revoked' ? start : null,
  'unrelated': 'exclude',
};

class _Store implements PremiumRepository {
  int reads = 0;
  Completer<PremiumAccess>? pending;
  PremiumAccess current = PremiumAccess.fromJson(sample('active', start));
  bool offline = false;
  @override
  Future<PremiumAccess> load(AuthState session) async {
    reads++;
    if (offline) throw StateError('offline');
    return pending?.future ?? current;
  }
}

void main() {
  test('server time determines both boundaries and revoked access wins', () {
    for (final (name, now) in [
      ('free', start),
      ('scheduled', '2031-12-30T23:59:54.999999+00:00'),
      ('active', start),
      ('active', '2031-12-30T23:59:59.999999Z'),
      ('expired', end),
      ('revoked', start),
      ('revoked', end),
    ]) {
      final status = PremiumAccess.fromJson(sample(name, now));
      expect(status.status.name, name);
      expect(status.toJson().length, 5);
      expect(status.toJson(), isNot(contains('unrelated')));
      expect(PremiumAccess.fromJson(status.toJson()).status, status.status);
    }
  });
  test('malformed or inconsistent responses never turn into plans', () {
    for (final bad in [
      sample('other', start),
      sample('active', end),
      sample('expired', start),
      sample('active', start)..['revoked_at'] = start,
      sample('scheduled', start),
      sample('active', start)..['starts_at'] = end,
      sample('active', start)..['expires_at'] = null,
      sample('free', start)..['expires_at'] = end,
      sample('free', start)..remove('starts_at'),
      sample('active', '2031-12-30T23:59:56'),
      sample('active', start)..['checked_at'] = 0,
      sample('active', start)..['checked_at'] = '2031-12-30T24:60:00Z',
    ]) {
      expect(() => PremiumAccess.fromJson(bad), throwsFormatException);
    }
  });

  late _Auth auth;
  late _Store store;
  late ProviderContainer container;
  final source = premiumAccessProvider;
  void mount() {
    auth = _Auth();
    store = _Store();
    container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(() => auth),
        premiumRepositoryProvider.overrideWithValue(store),
      ],
    );
    addTearDown(container.dispose);
    container.read(authControllerProvider);
    auth.login();
    container.listen(source, (_, _) {});
  }

  testWidgets('rechecks the server on start, expiry and foreground return', (
    tester,
  ) async {
    mount();
    store.current = PremiumAccess.fromJson(
      sample('scheduled', '2031-12-30T23:59:50Z'),
    );
    container.invalidate(source);
    expect(
      (await container.read(source.future)).status,
      PremiumStatus.scheduled,
    );
    store.current = PremiumAccess.fromJson(sample('active', start));
    await tester.pump(const Duration(seconds: 5));
    expect((await container.read(source.future)).status, PremiumStatus.active);
    store.offline = true;
    await tester.pump(const Duration(seconds: 5));
    await expectLater(container.read(source.future), throwsStateError);
    expect(container.read(source).asData, isNull);
    store
      ..offline = false
      ..current = PremiumAccess.fromJson(sample('revoked', end));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(Duration.zero);
    expect((await container.read(source.future)).status, PremiumStatus.revoked);
    final reads = store.reads;
    await tester.pump(const Duration(days: 1));
    expect(store.reads, reads);
  });
  testWidgets(
    'identity changes discard late results even on a new login to the same account',
    (tester) async {
      mount();
      final old = store.pending = Completer<PremiumAccess>();
      container
        ..invalidate(source)
        ..read(source);
      await tester.pump(Duration.zero);
      auth.login();
      store
        ..pending = null
        ..current = PremiumAccess.fromJson(sample('free', end));
      await tester.pump(Duration.zero);
      expect((await container.read(source.future)).status, PremiumStatus.free);
      old.complete(PremiumAccess.fromJson(sample('active', start)));
      await tester.pump(const Duration(seconds: 6));
      expect(container.read(source).requireValue.status, PremiumStatus.free);
      final reads = store.reads;
      auth.login(mfa: true);
      await tester.pump(Duration.zero);
      await expectLater(container.read(source.future), throwsStateError);
      expect(store.reads, reads);
    },
  );
}
