import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/auth/domain/sign_up_outcome.dart';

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

  /// Check the current server-approved version for this session only.
  Future<RegistrationStatus> registrationStatus(String userId);

  Future<RegistrationStatus> acceptRegistration({
    required String userId,
    required ConsentDecisions decision,
  });

  /// Addresses belong to Auth, never to the editable profile row.
  Future<EmailChange> readEmailChange(String userId);
  Future<EmailChange> requestEmailChange({
    required String userId,
    required String email,
  });

  /// Verify one of the two email change codes, only for this exact request.
  Future<EmailChange> verifyEmailChange({
    required String userId,
    required EmailChange expected,
    required String email,
    required String code,
  });

  /// Read and edit the current session's own profile. Both operations
  /// return the stored row without emitting an authentication event.
  Future<AppUser> readProfile(String userId);

  Future<AppUser> updateProfile({
    required String userId,
    String? displayName,
    AvatarEdit? avatar,
  });

  /// Creates an account.
  ///
  /// Whether the caller ends up signed in or on the code screen is the
  /// server's decision, reported back as [SignUpOutcome] — see that type
  /// for why the app must not assume either.
  ///
  /// Throws `WeakPasswordFailure` if the password is rejected. Does not
  /// distinguish an address that is already registered — surfacing that
  /// would let anyone test which addresses have accounts.
  Future<SignUpOutcome> signUpWithEmail({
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

  /// Verifies the six-digit code emailed at sign-up, and signs the user in.
  ///
  /// The link in the same email does the same thing; this exists because a
  /// code can be typed into the app that is already open, while a link
  /// hands the person to a browser and hopes they come back.
  ///
  /// Throws `InvalidCodeFailure` for a wrong, used or expired code.
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
    ConsentDecisions? consents,
  });

  /// Sends a six-digit code by SMS, **creating the account if there is
  /// none**.
  ///
  /// Phone sign-in and phone sign-up are the same act: there is no password
  /// to set and nothing to confirm afterwards, so asking someone to choose
  /// between two buttons that do the same thing would be asking about our
  /// data model. [displayName] is used only if an account is created.
  ///
  /// [phone] must be E.164 (`+905551112233`) — see `normalisePhone`.
  Future<void> startPhoneVerification({
    required String phone,
    String? displayName,
  });

  /// Verifies an SMS code and signs the user in.
  ///
  /// Throws `InvalidCodeFailure` for a wrong, used or expired code.
  Future<AppUser> verifyPhoneCode({
    required String phone,
    required String code,
    ConsentDecisions? consents,
  });

  /// Signs in with Google.
  ///
  /// Throws `ProviderUnavailableFailure` when the provider is not
  /// configured on the server — which is a deployment state, not a user
  /// error, and is why it is not folded into `unexpected`.
  Future<void> signInWithGoogle();
  Future<void> signInWithApple();

  /// Whether an account exists at [email].
  ///
  /// **The one place this app answers that question, and it is a
  /// deliberate exception.** Everywhere else — sign-in, sign-up, the
  /// failure messages — is written so that a registered address and an
  /// unknown one are indistinguishable (§1.11), because a form that tells
  /// them apart is a tool for discovering who has an account.
  ///
  /// The password-reset screen was exempted on purpose: someone who
  /// mistypes their address there is otherwise told a code is on its way,
  /// waits, and never learns that nothing was sent. Nothing else may call
  /// this — using it on sign-in would undo the enumeration safety of every
  /// other screen at once.
  Future<bool> isEmailRegistered(String email);

  /// Starts a password reset.
  ///
  /// Completes without error even when no such account exists, for the
  /// same reason sign-in is vague: a reset form that reports "no such
  /// user" is an account-enumeration endpoint. **Nothing is sent to an
  /// unregistered address** — the server accepts the request and does
  /// nothing, which is what makes the two cases indistinguishable without
  /// mailing strangers.
  Future<void> sendPasswordReset(String email);

  /// Verifies the six-digit code from a password-reset email.
  ///
  /// On success the user holds a session — that is what makes
  /// [updatePassword] possible — but it is a session they reached without
  /// typing a password, so the only thing the app offers next is setting
  /// one.
  ///
  /// Throws `InvalidCodeFailure` for a wrong, used or expired code.
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  });

  /// For signed-in settings. Keep old-password verification separate
  /// from a recovery session granted by a one-time code.
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  });

  /// Sets a new password for the signed-in user.
  ///
  /// Throws `WeakPasswordFailure` if the server rejects it, and
  /// `InvalidCredentialsFailure` if the session has expired in the
  /// meantime — a recovery window is short on purpose.
  Future<void> updatePassword(String newPassword);

  /// Ends the session and clears it from secure storage.
  ///
  /// [allDevices] revokes every refresh token the account has, not just
  /// this one. §1.11 requires it on the password-reset path: someone
  /// resetting a password they think was stolen has to be able to throw
  /// the thief out, and signing out of the phone in their hand does not
  /// do that.
  Future<void> signOut({bool allDevices = false});

  /// Deletes the account and everything that cascades from it.
  ///
  /// §1.11 lists this among the ends that must actually work, and §12
  /// makes it a right rather than a courtesy. It cannot be done from the
  /// client SDK — a user has no permission to delete their own auth row —
  /// so it goes through a `security definer` function that deletes
  /// exactly the caller and nothing else.
  ///
  /// Signs out afterwards: there is no session left to hold.
  Future<void> deleteAccount();

  /// Whether the signed-in user currently allows marketing messages.
  ///
  /// Read rather than cached: §12 makes the consent ledger the record of
  /// truth, and it can be written from another device. Returns false when
  /// nobody is signed in, which is also the answer for an account that has
  /// never been asked.
  Future<bool> marketingConsentGranted();

  /// Records a new decision about marketing messages.
  ///
  /// **Appends, never edits.** The ledger behind this is append-only by
  /// grant (see the auth_foundation migration): withdrawing consent writes
  /// a row saying so rather than deleting the row that gave it, because
  /// "did this person agree, and when, and to which version" has to stay
  /// answerable after the answer changes.
  ///
  /// [documentVersion] is the version of the consent text the user was
  /// shown. The caller passes it because the data layer has no business
  /// knowing where legal copy lives.
  Future<void> setMarketingConsent({
    required bool granted,
    required String documentVersion,
  });

  /// Reads any stored session and moves off [AuthUnknown].
  ///
  /// Start-up calls this once. Routing waits for it rather than guessing,
  /// so a returning user is never flashed the sign-in screen while their
  /// session is still being read out of the device's secure storage.
  Future<void> resolveStoredSession();

  /// Releases the state stream. Called when the provider is disposed.
  Future<void> dispose();
}
