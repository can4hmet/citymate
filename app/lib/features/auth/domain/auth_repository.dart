import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';

/// What the app needs from an identity provider, and nothing more.
///
/// Everything above this line is written against the interface, so screens
/// and controllers can be built and tested before a Supabase project
/// exists, and so swapping the provider later is a data-layer job rather
/// than a rewrite.
///
/// Methods throw `AuthFailure` on failure rather than returning a result
/// type. Failure here is genuinely exceptional — the common paths are
/// success and validation caught before the call — and `try/catch` over a
/// sealed type keeps call sites shorter than threading a wrapper through
/// every layer.
abstract interface class AuthRepository {
  /// Fires on every change: start-up resolution, sign-in, sign-out, token
  /// refresh, and the moment an email is confirmed.
  ///
  /// Emits [AuthUnknown] first, then a resolved state. Never closes.
  Stream<AuthState> authStateChanges();

  /// The state right now, without waiting for the stream.
  AuthState get currentState;

  /// Creates an account and sends the confirmation email.
  ///
  /// Does **not** sign the user in: the project requires a confirmed
  /// address, so the caller lands on the "check your email" step.
  ///
  /// Throws `WeakPasswordFailure` if the password is rejected. Does not
  /// distinguish an address that is already registered — surfacing that
  /// would let anyone test which addresses have accounts.
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required AccountType accountType,
    required ConsentDecisions consents,
  });

  /// Throws `InvalidCredentialsFailure` for any wrong-credential case, and
  /// `EmailNotConfirmedFailure` when the account exists but is unverified.
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  });

  /// Sends a fresh confirmation email. Rate-limited by the server.
  Future<void> resendConfirmationEmail(String email);

  /// Starts a password reset.
  ///
  /// Completes without error even when no such account exists, for the
  /// same reason sign-in is vague: a reset form that reports "no such
  /// user" is an account-enumeration endpoint.
  Future<void> sendPasswordReset(String email);

  /// Ends the session and clears it from secure storage.
  Future<void> signOut();

  /// Reads any stored session and moves off [AuthUnknown].
  ///
  /// Start-up calls this once. Routing waits for it rather than guessing,
  /// so a returning user is never flashed the sign-in screen while their
  /// session is still being read out of the device's secure storage.
  Future<void> resolveStoredSession();

  /// Releases the state stream. Called when the provider is disposed.
  Future<void> dispose();
}
