import 'dart:async';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';

/// An in-memory identity provider that behaves like the real one.
///
/// This is what every screen, controller and widget test runs against, so
/// it reproduces the parts of the contract that carry a decision rather
/// than just returning happy-path values: unconfirmed accounts cannot sign
/// in, repeated failures lock out, and none of sign-up, sign-in or reset
/// ever reveals whether an address is registered.
///
/// It is also how the app runs before a Supabase project is reachable, so
/// a broken network is never a blocked afternoon.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({List<SeedAccount> seed = const []}) {
    for (final account in seed) {
      _accounts[account.email.toLowerCase()] = _Account(
        id: 'fake-${_accounts.length + 1}',
        email: account.email.toLowerCase(),
        password: account.password,
        displayName: account.displayName,
        accountType: account.accountType,
        isConfirmed: account.isConfirmed,
      );
    }
  }

  /// Matches the lockout the server applies. Kept public so a test can
  /// assert the boundary without hard-coding a number that might drift.
  static const int maxAttempts = 5;

  final _accounts = <String, _Account>{};
  final _failedAttempts = <String, int>{};

  /// What each sign-up agreed to. The real provider writes this in a
  /// database trigger; keeping it here lets a test assert that the screen
  /// actually passed the decisions down instead of dropping them.
  final recordedConsents = <String, ConsentDecisions>{};
  final _controller = StreamController<AuthState>.broadcast();

  AuthState _state = const AuthState.unknown();

  @override
  AuthState get currentState => _state;

  @override
  Stream<AuthState> authStateChanges() {
    // Stream.multi rather than async*: its callback runs synchronously on
    // subscribe, so a listener sees the state as it was at that instant.
    // An async* generator only runs at its first yield, by which time the
    // state may already have moved on — a subscriber attaching during
    // start-up would miss AuthUnknown entirely and see only the resolved
    // value, which is exactly the ordering routing depends on.
    return Stream<AuthState>.multi((controller) {
      controller.add(_state);
      final subscription = _controller.stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
      );
      controller.onCancel = subscription.cancel;
    });
  }

  void _emit(AuthState next) {
    _state = next;
    if (!_controller.isClosed) _controller.add(next);
  }

  @override
  Future<void> resolveStoredSession() async {
    if (_state is AuthUnknown) _emit(const AuthState.guest());
  }

  /// Test hook: marks an address confirmed, as clicking the emailed link
  /// would.
  void confirmEmail(String email) {
    final account = _accounts[email.toLowerCase()];
    if (account != null) account.isConfirmed = true;
  }

  /// Test hook: how many accounts exist. Not part of the interface — the
  /// real provider would never expose this.
  int get accountCount => _accounts.length;

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required AccountType accountType,
    required ConsentDecisions consents,
  }) async {
    if (!PasswordPolicy.isAcceptable(password)) {
      throw const AuthFailure.weakPassword();
    }

    final key = email.toLowerCase();
    // A repeat sign-up must be indistinguishable from a first one. The
    // real service silently re-sends a confirmation instead of saying the
    // address is taken, and so does this.
    if (!_accounts.containsKey(key)) {
      _accounts[key] = _Account(
        id: 'fake-${_accounts.length + 1}',
        email: key,
        password: password,
        displayName: displayName,
        accountType: accountType,
        isConfirmed: false,
      );
      recordedConsents[key] = consents;
    }
    // Deliberately no state change: the address is unconfirmed, so there
    // is nothing to sign in to yet.
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    final key = email.toLowerCase();

    if ((_failedAttempts[key] ?? 0) >= maxAttempts) {
      throw const AuthFailure.rateLimited(retryAfter: Duration(minutes: 15));
    }

    final account = _accounts[key];
    if (account == null || account.password != password) {
      // Counting attempts per address rather than only on real accounts
      // keeps the timing of a hit and a miss the same.
      _failedAttempts[key] = (_failedAttempts[key] ?? 0) + 1;
      throw const AuthFailure.invalidCredentials();
    }

    if (!account.isConfirmed) {
      throw const AuthFailure.emailNotConfirmed();
    }

    _failedAttempts.remove(key);
    final user = account.toAppUser();
    _emit(AuthState.authenticated(user));
    return user;
  }

  @override
  Future<void> resendConfirmationEmail(String email) async {
    // Succeeds whether or not the address exists, for the usual reason.
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    // Same: an honest "no such account" here is an enumeration endpoint.
  }

  @override
  Future<void> signOut() async {
    _emit(const AuthState.guest());
  }

  @override
  Future<void> dispose() => _controller.close();
}

/// A seed account, for tests and demo runs that need one to already
/// exist before the first sign-in.
class SeedAccount {
  const SeedAccount({
    required this.email,
    required this.password,
    required this.displayName,
    this.accountType = AccountType.user,
    this.isConfirmed = true,
  });

  final String email;
  final String password;
  final String displayName;
  final AccountType accountType;
  final bool isConfirmed;
}

class _Account {
  _Account({
    required this.id,
    required this.email,
    required this.password,
    required this.displayName,
    required this.accountType,
    required this.isConfirmed,
  });

  final String id;
  final String email;
  final String password;
  final String displayName;
  final AccountType accountType;
  bool isConfirmed;

  AppUser toAppUser() => AppUser(
    id: id,
    email: email,
    displayName: displayName,
    accountType: accountType,
    isEmailConfirmed: isConfirmed,
  );
}
