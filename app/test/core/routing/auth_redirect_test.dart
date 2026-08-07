import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

const _user = AppUser(
  id: 'u1',
  email: 'ayse@example.com',
  displayName: 'Ayşe Yılmaz',
  accountType: AccountType.user,
  isEmailConfirmed: true,
);

void main() {
  group('while the stored session is still being read', () {
    test('holds everyone on the splash screen', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.unknown(),
          location: AppRoutes.home,
        ),
        AppRoutes.splash,
      );
    });

    test('does not redirect the splash screen to itself', () {
      expect(
        resolveAuthRedirect(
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
      for (final location in [AppRoutes.home, '/showcase/renkler']) {
        expect(
          resolveAuthRedirect(state: const AuthState.guest(), location: location),
          isNull,
          reason: '$location is public',
        );
      }
    });

    test('are sent to sign-in when they open a screen that needs an account, '
        'carrying where they were going', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.guest(),
          location: AppRoutes.account,
        ),
        AppRoutes.signInPathReturningTo(AppRoutes.account),
      );
    });

    test('leave the splash screen once the session resolves', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.guest(),
          location: AppRoutes.splash,
        ),
        AppRoutes.home,
      );
    });
  });

  group('signed-in users', () {
    test('are returned to what they were doing, not dumped on the home '
        'screen', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.authenticated(_user),
          location: AppRoutes.signInPathReturningTo(AppRoutes.account),
        ),
        AppRoutes.account,
      );
    });

    test('go home from sign-in when there was no pending intent', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.authenticated(_user),
          location: AppRoutes.signIn,
        ),
        AppRoutes.home,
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
          resolveAuthRedirect(
            state: const AuthState.authenticated(_user),
            location: location,
          ),
          isNotNull,
          reason: '$location should not stay open to a signed-in user',
        );
      }
    });

    test('are left alone everywhere else', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.authenticated(_user),
          location: AppRoutes.account,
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
        resolveAuthRedirect(
          state: const AuthState.authenticated(_user),
          location: hostile,
        ),
        AppRoutes.home,
      );
    });

    test('refuses a destination that would send the user straight back to '
        'sign-in', () {
      expect(
        resolveAuthRedirect(
          state: const AuthState.authenticated(_user),
          location: AppRoutes.signInPathReturningTo(AppRoutes.signIn),
        ),
        AppRoutes.home,
      );
    });
  });
}
