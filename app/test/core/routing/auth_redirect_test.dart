import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = AppUser(
  id: 'u1',
  email: 'ayse@example.com',
  displayName: 'Ayşe Yılmaz',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);

const _approved = AuthState.authenticated(
  _user,
  registration: RegistrationStatus.accepted,
);

/// Every group below is about behaviour *after* the first-run flow, so
/// they all pass `onboardingCompleted: true` — the flag's own gating rules
/// get their own group further down.
String? _redirect({
  required AuthState state,
  required String location,
  String? city,
}) => resolveAuthRedirect(
  state: state,
  location: location,
  onboardingCompleted: true,
  selectedCitySlug: city,
);

void main() {
  group('second factor gate', () {
    const pending = AuthState.authenticated(_user, requiresSecondFactor: true);
    test('precedes consent, settings and password recovery', () {
      for (final location in [
        AppRoutes.home,
        AppRoutes.settings,
        AppRoutes.registration,
        AppRoutes.newPassword,
      ]) {
        expect(
          _redirect(state: pending, location: location),
          AppRoutes.secondFactor,
        );
      }
      const recovery = AuthState.authenticated(
        _user,
        requiresPasswordReset: true,
        requiresSecondFactor: true,
      );
      expect(
        _redirect(state: recovery, location: AppRoutes.newPassword),
        AppRoutes.secondFactor,
      );
      expect(
        _redirect(state: recovery, location: AppRoutes.secondFactor),
        isNull,
      );
      expect(
        _redirect(
          state: const AuthState.authenticated(
            _user,
            requiresPasswordReset: true,
          ),
          location: AppRoutes.secondFactor,
        ),
        AppRoutes.newPassword,
      );
    });
    test('preserves only a safe destination through MFA', () {
      final destination = AppRoutes.authPath(
        AppRoutes.secondFactor,
        returnTo: AppRoutes.settings,
      );
      expect(
        _redirect(
          state: pending,
          location: AppRoutes.signInPathReturningTo(AppRoutes.settings),
        ),
        destination,
      );
      expect(
        _redirect(state: _approved, location: destination),
        AppRoutes.settings,
      );
      expect(
        _redirect(state: const AuthState.guest(), location: destination),
        AppRoutes.signInPathReturningTo(AppRoutes.settings),
      );
      expect(safeReturnTarget(AppRoutes.secondFactor), AppRoutes.home);
    });
  });
  group('while the stored session is still being read', () {
    test('holds everyone on the splash screen', () {
      expect(
        _redirect(state: const AuthState.unknown(), location: AppRoutes.home),
        AppRoutes.splash,
      );
    });

    test('does not redirect the splash screen to itself', () {
      expect(
        _redirect(
          state: const AuthState.unknown(),
          location: AppRoutes.splash,
        ),
        isNull,
        reason: 'returning the current location loops go_router',
      );
    });
  });

  group('guests', () {
    test('explore public screens without being asked to sign in', () {
      // §1.11: a visitor may browse freely. A guard that sends guests to
      // sign-in on open would destroy the product's whole first impression.
      for (final location in ['/showcase/renkler', AppRoutes.citySelect]) {
        expect(
          _redirect(state: const AuthState.guest(), location: location),
          isNull,
          reason: '$location is public',
        );
      }
    });

    test('are sent to sign-in when they open a screen that needs an account, '
        'carrying where they were going', () {
      expect(
        _redirect(
          state: const AuthState.guest(),
          location: AppRoutes.newPassword,
        ),
        AppRoutes.signInPathReturningTo(AppRoutes.newPassword),
      );
    });

    test('walk into settings, because most of it is about the device', () {
      // It used to be guarded, and that made the one button on the map a
      // trapdoor: a visitor who tapped it to change the theme or read the
      // privacy policy was asked to sign in first. The rows that need an
      // account are guarded one by one instead.
      expect(
        _redirect(state: const AuthState.guest(), location: AppRoutes.settings),
        isNull,
      );
    });

    test('leave the splash screen once the session resolves', () {
      expect(
        _redirect(state: const AuthState.guest(), location: AppRoutes.splash),
        AppRoutes.citySelect,
      );
    });
  });

  group('the root is a question about which city', () {
    // §2: the app is about one city. `/` is not a screen — it resolves to
    // the chosen city, or to the choice of one.
    test('sends someone who has not chosen yet to the picker', () {
      expect(
        _redirect(state: const AuthState.guest(), location: AppRoutes.home),
        AppRoutes.citySelect,
      );
    });

    test('sends someone who has chosen straight into their city', () {
      expect(
        _redirect(
          state: const AuthState.guest(),
          location: AppRoutes.home,
          city: 'mersin',
        ),
        '/sehir/mersin',
      );
    });

    test('does the same for a signed-in user', () {
      expect(
        _redirect(
          state: _approved,
          location: AppRoutes.home,
          city: 'mersin',
        ),
        '/sehir/mersin',
      );
    });

    test('leaves a city screen alone once it is reached', () {
      expect(
        _redirect(
          state: const AuthState.guest(),
          location: '/sehir/mersin',
          city: 'mersin',
        ),
        isNull,
        reason: 'returning the current location loops go_router',
      );
    });

    test('carries the chosen city through the splash', () {
      expect(
        _redirect(
          state: const AuthState.guest(),
          location: AppRoutes.splash,
          city: 'mersin',
        ),
        '/sehir/mersin',
      );
    });
  });

  group('registration proof', () {
    test('only mandatory documents are accessible while pending', () {
      for (final status in RegistrationStatus.values) {
        if (status == RegistrationStatus.accepted) continue;
        final state = AuthState.authenticated(_user, registration: status);
        final gate = _redirect(state: state, location: AppRoutes.settings)!;
        expect(Uri.parse(gate).path, AppRoutes.registration);
        expect(_redirect(state: state, location: gate), isNull);
        expect(_redirect(state: _approved, location: gate), AppRoutes.settings);
        expect(
          _redirect(state: state, location: '/hukuki/terms_of_service'),
          isNull,
        );
        expect(_redirect(state: state, location: '/hukuki/unknown'), isNotNull);
        expect(
          _redirect(state: state, location: AppRoutes.newPassword),
          AppRoutes.registration,
        );
      }
    });

    test('a guest or forged approval cannot unlock a session', () {
      expect(
        _redirect(
          state: const AuthState.guest(),
          location: AppRoutes.registration,
        ),
        AppRoutes.signIn,
      );
      expect(safeReturnTarget(AppRoutes.registration), AppRoutes.home);
      expect(
        _redirect(
          state: const AuthState.authenticated(_user),
          location: '/kayit?approved=true&from=https://bad.example',
        ),
        AppRoutes.registration,
      );
    });
  });

  group('password recovery', () {
    const recovery = AuthState.authenticated(
      _user,
      requiresPasswordReset: true,
    );

    test('waits for the splash sequence before locking navigation', () {
      expect(
        resolveAuthRedirect(
          state: recovery,
          location: AppRoutes.newPassword,
          onboardingCompleted: false,
          splashSequenceDone: false,
        ),
        AppRoutes.splash,
      );
    });

    test('allows only password entry regardless of return target or city', () {
      for (final location in [
        AppRoutes.splash,
        AppRoutes.onboarding,
        AppRoutes.home,
        AppRoutes.settings,
        AppRoutes.cityPath('mersin'),
        AppRoutes.verifyCode,
        AppRoutes.signInPathReturningTo(AppRoutes.settings),
      ]) {
        expect(
          resolveAuthRedirect(
            state: recovery,
            location: location,
            onboardingCompleted: false,
            selectedCitySlug: 'mersin',
          ),
          AppRoutes.newPassword,
          reason: location,
        );
      }
      expect(
        _redirect(state: recovery, location: AppRoutes.newPassword),
        isNull,
      );
    });
  });

  group('signed-in users', () {
    test('are returned to what they were doing, not dumped on the home '
        'screen', () {
      expect(
        _redirect(
          state: _approved,
          location: AppRoutes.signInPathReturningTo(AppRoutes.newPassword),
        ),
        AppRoutes.newPassword,
      );
    });

    test('go to their city from sign-in when there was no pending intent', () {
      expect(
        _redirect(
          state: _approved,
          location: AppRoutes.signIn,
          city: 'mersin',
        ),
        '/sehir/mersin',
      );
    });

    test('cannot be bounced back to an auth screen once signed in', () {
      for (final location in [
        AppRoutes.signIn,
        AppRoutes.signUp,
        AppRoutes.forgotPassword,
        AppRoutes.splash,
      ]) {
        expect(
          _redirect(
            state: _approved,
            location: location,
          ),
          isNotNull,
          reason: '$location should not stay open to a signed-in user',
        );
      }
    });

    test('are left alone everywhere else', () {
      expect(
        _redirect(
          state: _approved,
          location: AppRoutes.settings,
        ),
        isNull,
      );
    });
  });

  group('return-to-intent safety', () {
    test('refuses an off-site destination', () {
      // A deep link could otherwise carry ?from=https://evil.example and
      // the app would obligingly navigate there after sign-in.
      final hostile = AppRoutes.signInPathReturningTo('https://evil.example');
      expect(
        _redirect(
          state: _approved,
          location: hostile,
        ),
        AppRoutes.citySelect,
      );
    });

    test('refuses a destination that would send the user straight back to '
        'sign-in', () {
      expect(
        _redirect(
          state: _approved,
          location: AppRoutes.signInPathReturningTo(AppRoutes.signIn),
        ),
        AppRoutes.citySelect,
      );
    });
  });

  group('first run — before onboarding has been completed', () {
    test('a guest is sent to the onboarding flow from anywhere', () {
      for (final location in [
        AppRoutes.home,
        AppRoutes.settings,
        AppRoutes.signIn,
        '/showcase/renkler',
      ]) {
        expect(
          resolveAuthRedirect(
            state: const AuthState.guest(),
            location: location,
            onboardingCompleted: false,
          ),
          AppRoutes.onboarding,
          reason: '$location should not be reachable before onboarding',
        );
      }
    });

    test('does not redirect the onboarding flow to itself', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.guest(),
          location: AppRoutes.onboarding,
          onboardingCompleted: false,
        ),
        isNull,
      );
    });

    test('a signed-in user is never gated by the flag — an account is '
        'proof onboarding already happened', () {
      expect(
        resolveAuthRedirect(
          state: _approved,
          location: AppRoutes.settings,
          onboardingCompleted: false,
        ),
        isNull,
      );
    });

    test('an unresolved session still holds on the splash, regardless of '
        'the flag', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.unknown(),
          location: AppRoutes.home,
          onboardingCompleted: false,
        ),
        AppRoutes.splash,
      );
    });
  });

  group('after onboarding has been completed', () {
    test('the flow itself is no longer reachable — it sends the guest on '
        'instead of showing it again', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.guest(),
          location: AppRoutes.onboarding,
          onboardingCompleted: true,
        ),
        AppRoutes.citySelect,
      );
    });

    test('returning to it after signing in also lands on home, not a loop', () {
      expect(
        resolveAuthRedirect(
          state: _approved,
          location: AppRoutes.onboarding,
          onboardingCompleted: true,
        ),
        isNotNull,
      );
    });
  });
}
