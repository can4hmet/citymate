import 'dart:async';

import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The identity provider in use.
///
/// Deliberately unimplemented rather than defaulting to the fake. A fake
/// default would mean that forgetting the override in a release build
/// produces an app that *works* — signing people into an in-memory store
/// that forgets them on restart and never talks to the server. Throwing
/// turns that mistake into an immediate, obvious failure instead of a
/// subtle one.
///
/// bootstrap.dart overrides it with `SupabaseAuthRepository`; tests
/// override it with `FakeAuthRepository`.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  throw UnimplementedError(
    'authRepositoryProvider must be overridden in ProviderScope',
  );
});

/// Who is signed in, kept live for the whole app.
///
/// A plain [NotifierProvider] rather than an autoDispose one: routing
/// reads this on every navigation, and letting it dispose between reads
/// would re-enter [AuthUnknown] and bounce the user to the splash screen
/// mid-session.
final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  // A fresh login invalidates any open confirmation, even for identical
  // user fields and identical registration and MFA state.
  @override
  bool updateShouldNotify(AuthState previous, AuthState next) =>
      previous != next || !identical(previous.sessionKey, next.sessionKey);

  @override
  AuthState build() {
    final repository = ref.watch(authRepositoryProvider);

    final subscription = repository.authStateChanges().listen((next) {
      final active = state;
      // Only an in-place refresh may carry an already accepted decision.
      if (next is AuthAuthenticated &&
          !next.requiresSecondFactor &&
          !active.requiresSecondFactor &&
          !next.requiresPasswordReset &&
          active.isAuthenticated &&
          !active.requiresPasswordReset &&
          !active.needsRegistration &&
          active.user?.id == next.user.id &&
          identical(active.sessionKey, next.sessionKey)) {
        state = AuthState.authenticated(
          next.user,
          sessionKey: next.sessionKey,
          registration: RegistrationStatus.accepted,
        );
        return;
      }
      state = next;
      if (next.needsRegistration &&
          !next.requiresPasswordReset &&
          !next.requiresSecondFactor) {
        unawaited(checkRegistration());
      }
    });
    ref.onDispose(subscription.cancel);

    return repository.currentState;
  }

  Future<void> checkRegistration() => _resolveRegistration(null);

  Future<void> acceptRegistration(
    String userId,
    ConsentDecisions decision,
  ) async {
    if (state.user?.id != userId) return;
    await _resolveRegistration(decision);
  }

  Future<void> _resolveRegistration(ConsentDecisions? decision) async {
    final current = state;
    if (current is! AuthAuthenticated ||
        current.requiresSecondFactor ||
        current.requiresPasswordReset ||
        !current.needsRegistration ||
        current.registration == RegistrationStatus.saving) {
      return;
    }
    final user = current.user;
    final repository = ref.read(authRepositoryProvider);
    final pending = AuthState.authenticated(
      user,
      sessionKey: current.sessionKey,
      registration: decision == null
          ? RegistrationStatus.checking
          : RegistrationStatus.saving,
    );
    state = pending;
    RegistrationStatus result;
    try {
      result = decision == null
          ? await repository.registrationStatus(user.id)
          : await repository.acceptRegistration(
              userId: user.id,
              decision: decision,
            );
    } on Object {
      result = decision == null
          ? RegistrationStatus.failed
          : RegistrationStatus.saveFailed;
    }
    // An intervening auth event, even a new login as the same user,
    // invalidates the previous attempt and any late success it returns.
    if (!ref.mounted || !identical(state, pending)) return;
    state = AuthState.authenticated(
      user,
      sessionKey: current.sessionKey,
      registration: result,
    );
  }

  /// Ends the session. Kept here rather than on a screen because signing
  /// out is reachable from several places and must behave identically
  /// from all of them.
  ///
  /// Does not rethrow: a sign-out that fails to reach the server has still
  /// cleared the local session, and leaving the user apparently signed in
  /// because the network was down would be worse than the lost round trip.
  Future<void> signOut() async {
    final signingOut = state;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } on Object {
      // GoTrue clears the local session before remote revocation. That
      // response can arrive after disposal or even after a fresh sign-in.
      if (ref.mounted && identical(state, signingOut)) {
        state = const AuthState.guest();
      }
    }
  }
}
