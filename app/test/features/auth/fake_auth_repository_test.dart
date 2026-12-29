import 'package:citymate/features/auth/data/fake_auth_repository.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:flutter_test/flutter_test.dart';

/// The fake is not a toy: every screen and controller is tested against it,
/// so a behaviour it gets wrong is a behaviour the whole app gets wrong.
/// These tests pin the parts of the contract that carry a decision — above
/// all the ones that exist to avoid leaking who has an account.
const _consents = ConsentDecisions(
  documentVersion: '2026.08-test',
  accepted: true,
);

void main() {
  late FakeAuthRepository repository;

  setUp(() => repository = FakeAuthRepository());
  tearDown(() => repository.dispose());

  Future<void> registerAndConfirm() async {
    await repository.signUpWithEmail(
      email: 'ayse@example.com',
      password: 'CokGuclu!2026',
      displayName: 'Ayşe Yılmaz',
      accountType: AccountType.user,
      consents: _consents,
    );
    repository.confirmEmail('ayse@example.com');
  }

  test(
    'settings requires the old password and retains the active session',
    () async {
      await registerAndConfirm();
      const email = 'ayse@example.com';
      const previous = 'CokGuclu!2026';
      const next = 'DahaGuclu!2027';
      final owner = await repository.signInWithEmail(
        email: email,
        password: previous,
      );
      final key = repository.currentState.sessionKey;
      Future<void> change(String current) => repository.changePassword(
        userId: owner.id,
        currentPassword: current,
        newPassword: next,
      );
      await expectLater(
        change('wrong'),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      await change(previous);
      expect(repository.currentState.sessionKey, same(key));
      await repository.signOut();
      await expectLater(
        repository.signInWithEmail(email: email, password: previous),
        throwsA(isA<InvalidCredentialsFailure>()),
      );
      expect(
        (await repository.signInWithEmail(email: email, password: next)).id,
        owner.id,
      );
    },
  );

  group('start-up', () {
    test('resolves to guest when there is no stored session', () async {
      expect(repository.currentState, isA<AuthUnknown>());
      await repository.resolveStoredSession();
      expect(repository.currentState, isA<AuthGuest>());
    });

    test('emits unknown before it emits a resolved state', () async {
      final seen = <AuthState>[];
      final sub = repository.authStateChanges().listen(seen.add);
      await repository.resolveStoredSession();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(seen.first, isA<AuthUnknown>());
      expect(seen.last, isA<AuthGuest>());
    });
  });

  group('sign-up', () {
    test('does not sign the new account in', () async {
      await repository.resolveStoredSession();
      await repository.signUpWithEmail(
        email: 'ayse@example.com',
        password: 'CokGuclu!2026',
        displayName: 'Ayşe Yılmaz',
        accountType: AccountType.user,
        consents: _consents,
      );

      expect(
        repository.currentState,
        isA<AuthGuest>(),
        reason: 'the address is unconfirmed, so there is no session yet',
      );
    });

    test('rejects a password the policy would not accept', () {
      expect(
        () => repository.signUpWithEmail(
          email: 'ayse@example.com',
          password: '123',
          displayName: 'Ayşe Yılmaz',
          accountType: AccountType.user,
          consents: _consents,
        ),
        throwsA(isA<WeakPasswordFailure>()),
      );
    });

    test('a second sign-up for the same address looks identical to the '
        'first, so the form cannot be used to discover accounts', () async {
      await repository.signUpWithEmail(
        email: 'ayse@example.com',
        password: 'CokGuclu!2026',
        displayName: 'Ayşe Yılmaz',
        accountType: AccountType.user,
        consents: _consents,
      );

      await expectLater(
        repository.signUpWithEmail(
          email: 'ayse@example.com',
          password: 'BaskaBiri!2026',
          displayName: 'Başka Biri',
          accountType: AccountType.user,
          consents: _consents,
        ),
        completes,
      );
    });

    test('keeps the chosen account type', () async {
      await repository.signUpWithEmail(
        email: 'firma@example.com',
        password: 'CokGuclu!2026',
        displayName: 'Mahalle Eczanesi',
        accountType: AccountType.business,
        consents: _consents,
      );
      repository.confirmEmail('firma@example.com');

      final user = await repository.signInWithEmail(
        email: 'firma@example.com',
        password: 'CokGuclu!2026',
      );
      expect(user.accountType, AccountType.business);
    });
  });

  group('sign-in', () {
    test('signs a confirmed account in and publishes the state', () async {
      await registerAndConfirm();
      final user = await repository.signInWithEmail(
        email: 'ayse@example.com',
        password: 'CokGuclu!2026',
      );

      expect(user.displayName, 'Ayşe Yılmaz');
      expect(repository.currentState, isA<AuthAuthenticated>());
      expect(repository.currentState.user?.id, user.id);
    });

    test('an unknown address and a wrong password fail identically', () async {
      await registerAndConfirm();

      Object? failureForUnknownAddress;
      Object? failureForWrongPassword;
      try {
        await repository.signInWithEmail(
          email: 'kimse@example.com',
          password: 'CokGuclu!2026',
        );
      } on AuthFailure catch (e) {
        failureForUnknownAddress = e;
      }
      try {
        await repository.signInWithEmail(
          email: 'ayse@example.com',
          password: 'YanlisSifre!9',
        );
      } on AuthFailure catch (e) {
        failureForWrongPassword = e;
      }

      expect(failureForUnknownAddress, isA<InvalidCredentialsFailure>());
      expect(
        failureForWrongPassword.runtimeType,
        failureForUnknownAddress.runtimeType,
        reason: 'a difference here tells an attacker the address exists',
      );
    });

    test('refuses an account whose address is not confirmed yet', () async {
      await repository.signUpWithEmail(
        email: 'ayse@example.com',
        password: 'CokGuclu!2026',
        displayName: 'Ayşe Yılmaz',
        accountType: AccountType.user,
        consents: _consents,
      );

      expect(
        () => repository.signInWithEmail(
          email: 'ayse@example.com',
          password: 'CokGuclu!2026',
        ),
        throwsA(isA<EmailNotConfirmedFailure>()),
      );
    });

    test('locks out after repeated failures rather than allowing '
        'unlimited guesses', () async {
      await registerAndConfirm();

      for (var i = 0; i < FakeAuthRepository.maxAttempts; i++) {
        await expectLater(
          repository.signInWithEmail(
            email: 'ayse@example.com',
            password: 'yanlis$i',
          ),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
      }

      // Even the correct password is refused once the limit is hit.
      await expectLater(
        repository.signInWithEmail(
          email: 'ayse@example.com',
          password: 'CokGuclu!2026',
        ),
        throwsA(isA<RateLimitedFailure>()),
      );
    });
  });

  group('password reset', () {
    test(
      'only a successful password change releases the recovery session',
      () async {
        await registerAndConfirm();
        const email = 'ayse@example.com';
        await repository.sendPasswordReset(email);
        await repository.verifyPasswordResetCode(
          email: email,
          code: FakeAuthRepository.validCode,
        );

        final recovery = repository.currentState;
        final normal = AuthState.authenticated(recovery.user!);
        expect(recovery.requiresPasswordReset, isTrue);
        expect(recovery, isNot(normal));
        await expectLater(
          repository.updatePassword('123'),
          throwsA(isA<WeakPasswordFailure>()),
        );
        expect(repository.currentState, recovery);

        await repository.updatePassword('YeniSifre2026');
        expect(repository.currentState, normal);
        expect(repository.currentState.requiresPasswordReset, isFalse);
      },
    );

    test('completes for an unknown address, so the form cannot be used '
        'to discover accounts', () async {
      await expectLater(
        repository.sendPasswordReset('kimse@example.com'),
        completes,
      );
    });
  });

  group('sign-out', () {
    test('returns to guest rather than to unknown', () async {
      await registerAndConfirm();
      await repository.signInWithEmail(
        email: 'ayse@example.com',
        password: 'CokGuclu!2026',
      );

      await repository.signOut();

      expect(repository.currentState, isA<AuthGuest>());
    });
  });
}
