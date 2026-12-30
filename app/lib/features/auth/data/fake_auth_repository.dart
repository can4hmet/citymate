import 'dart:async';

import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/display_name.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/auth/domain/sign_up_outcome.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';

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
        hasAcceptedDocuments: account.hasAcceptedDocuments,
      );
    }
  }

  /// Matches the lockout the server applies. Kept public so a test can
  /// assert the boundary without hard-coding a number that might drift.
  static const int maxAttempts = 5;

  final _accounts = <String, _Account>{};
  final _failedAttempts = <String, int>{};

  /// Only explicit decisions made during the current test.
  final recordedConsents = <String, ConsentDecisions>{};

  /// The latest marketing decision per account, as the newest ledger row
  /// would be on the server. Absent means "never changed since sign-up".
  final _marketingLedger = <String, bool>{};

  /// Which document version each later decision was made against. Kept so
  /// a test can assert the screen passes a real version rather than a
  /// placeholder — §12 treats the version as part of the consent.
  final recordedConsentVersions = <String, String>{};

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

  /// Mirrors the project's *Confirm email* setting.
  ///
  /// True is the safer default for tests — it is the shape with more steps
  /// in it. A test that wants the other arrangement (confirmation off, the
  /// account live immediately) flips this.
  bool requiresEmailConfirmation = true;

  @override
  Future<SignUpOutcome> signUpWithEmail({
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

    // **What a repeat sign-up does depends on the confirmation setting,
    // because that is what the real server does.** With confirmation on,
    // GoTrue silently re-sends rather than admitting the address is taken
    // — the enumeration-safe behaviour §1.11 wants. With it off there is
    // no email to re-send, so it answers `422 user_already_exists` and the
    // fact is public whether the app likes it or not.
    if (_accounts.containsKey(key) && !requiresEmailConfirmation) {
      throw const AuthFailure.emailAlreadyRegistered();
    }

    if (!_accounts.containsKey(key)) {
      _accounts[key] = _Account(
        id: 'fake-${_accounts.length + 1}',
        email: key,
        password: password,
        displayName: displayName,
        accountType: accountType,
        isConfirmed: false,
      );
    }
    final account = _accounts[key]!;
    if (!requiresEmailConfirmation) {
      // Confirmation switched off: the server hands back a session with
      // the account, so there is nothing to verify and nothing to send.
      account.isConfirmed = true;
      _record(key, consents);
      _emit(AuthState.authenticated(account.toAppUser()));
      return SignUpOutcome.signedIn;
    }

    // The confirmation goes out on every attempt, including a repeat: the
    // real service re-sends rather than saying the address is taken, and
    // the code screen after this has to have something to check against.
    sentCodes[key] = validCode;
    // Deliberately no state change: the address is unconfirmed, so there
    // is nothing to sign in to yet.
    return SignUpOutcome.verificationRequired;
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
    if (_accounts.containsKey(email.toLowerCase())) {
      sentCodes[email.toLowerCase()] = validCode;
    }
  }

  /// The code every fake account is sent.
  ///
  /// Fixed rather than random so a test can type it, and public so no test
  /// has to hard-code six digits that might later change.
  static const String validCode = '123456';
  static const String newEmailCode = '654321';

  /// Where a code has been sent, keyed by address or phone number. A test
  /// asserts on this to prove the screen actually asked for one instead of
  /// jumping to the code entry on its own.
  final sentCodes = <String, String>{};

  /// Wrong codes per destination, for the lockout.
  final _codeAttempts = <String, int>{};

  /// Flipped by a test to make Google behave like a project that has not
  /// enabled the provider — which is what every real project does until
  /// someone switches it on, and therefore the case worth covering.
  bool googleEnabled = false;
  bool appleEnabled = false;

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
    ConsentDecisions? consents,
  }) async {
    final key = email.toLowerCase();
    final account = _accounts[key];
    if (account == null) throw const AuthFailure.invalidCode();
    _checkCode(key, code);

    account.isConfirmed = true;
    if (consents != null) _record(key, consents);
    final user = account.toAppUser();
    _emit(AuthState.authenticated(user));
    return user;
  }

  @override
  Future<void> startPhoneVerification({
    required String phone,
    String? displayName,
  }) async {
    // Phone sign-in creates the account on first use, exactly as the real
    // provider does — there is no separate "sign up by phone".
    _accounts.putIfAbsent(
      phone,
      () => _Account(
        id: 'fake-${_accounts.length + 1}',
        email: null,
        phone: phone,
        password: null,
        displayName: displayName?.trim().isNotEmpty ?? false
            ? displayName!.trim()
            : 'Kullanıcı',
        accountType: AccountType.user,
        // Nothing to confirm separately: verifying the code *is* the
        // confirmation.
        isConfirmed: true,
      ),
    );
    sentCodes[phone] = validCode;
  }

  @override
  Future<AppUser> verifyPhoneCode({
    required String phone,
    required String code,
    ConsentDecisions? consents,
  }) async {
    final account = _accounts[phone];
    if (account == null) throw const AuthFailure.invalidCode();
    _checkCode(phone, code);

    if (consents != null) _record(phone, consents);
    final user = account.toAppUser();
    _emit(AuthState.authenticated(user));
    return user;
  }

  @override
  Future<void> signInWithGoogle() => _social('Google', googleEnabled);

  @override
  Future<void> signInWithApple() => _social('Apple', appleEnabled);

  Future<void> _social(String name, bool enabled) async {
    if (!enabled) throw AuthFailure.providerUnavailable(name);
    final key = name.toLowerCase();
    final email = '$key-user@example.com';
    final account = _accounts.putIfAbsent(
      email,
      () => _Account(
        id: 'fake-$key',
        email: email,
        password: null,
        displayName: '$name Kullanıcısı',
        accountType: AccountType.user,
        isConfirmed: true,
      ),
    );
    _emit(AuthState.authenticated(account.toAppUser()));
  }

  /// Shared by both code paths: counts wrong answers per destination and
  /// locks out at the same threshold a password does, because a six-digit
  /// code is a far easier thing to guess than a password.
  void _checkCode(String key, String code) {
    if ((_codeAttempts[key] ?? 0) >= maxAttempts) {
      throw const AuthFailure.rateLimited(retryAfter: Duration(minutes: 15));
    }
    if (sentCodes[key] != code.trim()) {
      _codeAttempts[key] = (_codeAttempts[key] ?? 0) + 1;
      throw const AuthFailure.invalidCode();
    }
    _codeAttempts.remove(key);
    // A code is single-use. Verifying twice with the same digits is what
    // an intercepted code looks like.
    sentCodes.remove(key);
  }

  @override
  Future<bool> isEmailRegistered(String email) async =>
      _accounts.containsKey(email.trim().toLowerCase());

  @override
  Future<void> sendPasswordReset(String email) async {
    // Succeeds whether or not the address exists — an honest "no such
    // account" here is an enumeration endpoint. The code is only actually
    // created for a real account, so a stranger's address gets a cheerful
    // answer and nothing else, exactly as the server does.
    final key = email.toLowerCase();
    if (_accounts.containsKey(key)) sentCodes[key] = validCode;
  }

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    final key = email.toLowerCase();
    final account = _accounts[key];
    if (account == null) throw const AuthFailure.invalidCode();
    _checkCode(key, code);

    // A recovery session: signed in, but reached without a password.
    account.isConfirmed = true;
    _emit(
      AuthState.authenticated(account.toAppUser(), requiresPasswordReset: true),
    );
  }

  @override
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    final account = _accounts[_registrationKey(userId)];
    if (account == null || account.password != currentPassword) {
      throw const AuthFailure.invalidCredentials();
    }
    if (currentPassword == newPassword ||
        !PasswordPolicy.isAcceptable(newPassword)) {
      throw const AuthFailure.weakPassword();
    }
    account.password = newPassword;
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (!PasswordPolicy.isAcceptable(newPassword)) {
      throw const AuthFailure.weakPassword();
    }
    final email = _emailOfCurrentUser();
    final account = email == null ? null : _accounts[email];
    if (account == null) throw const AuthFailure.invalidCredentials();
    account.password = newPassword;
    if (_state.requiresPasswordReset) {
      _emit(AuthState.authenticated(account.toAppUser()));
    }
  }

  @override
  Future<void> deleteAccount() async {
    final key = _currentAccountKey();
    if (key == null || _state.requiresPasswordReset) {
      throw const AuthFailure.invalidCredentials();
    }
    _accounts.remove(key);
    recordedConsents.remove(key);
    _marketingLedger.remove(key);
    _emit(const AuthState.guest());
  }

  /// Set by a global sign-out, so a test can assert the difference between
  /// leaving this phone and revoking every session the account has.
  bool signedOutEverywhere = false;

  @override
  Future<void> signOut({bool allDevices = false}) async {
    if (allDevices) signedOutEverywhere = true;
    _emit(const AuthState.guest());
  }

  String _registrationKey(String userId) {
    if (_state.user?.id != userId || _state.requiresPasswordReset) {
      throw const AuthFailure.invalidCredentials();
    }
    return _accounts.entries.singleWhere((e) => e.value.id == userId).key;
  }

  @override
  Future<RegistrationStatus> registrationStatus(String userId) async {
    final key = _registrationKey(userId);
    return _accounts[key]!.hasAcceptedDocuments ||
            recordedConsents.containsKey(key)
        ? RegistrationStatus.accepted
        : RegistrationStatus.required;
  }

  RegistrationStatus _record(String key, ConsentDecisions decision) {
    if (!decision.accepted) throw const AuthFailure.invalidCredentials();
    if (decision.documentVersion != LegalDocuments.currentVersion) {
      return RegistrationStatus.outdated;
    }
    recordedConsents[key] = decision;
    return RegistrationStatus.accepted;
  }

  @override
  Future<RegistrationStatus> acceptRegistration({
    required String userId,
    required ConsentDecisions decision,
  }) async => _record(_registrationKey(userId), decision);

  @override
  Future<EmailChange> readEmailChange(String userId) async {
    final account = _accounts[_registrationKey(userId)]!;
    final current = account.email;
    if (current == null || !account.isConfirmed) {
      throw const AuthFailure.invalidCredentials();
    }
    if (current != _state.user?.email) {
      _emit(
        AuthState.authenticated(
          account.toAppUser(),
          sessionKey: _state.sessionKey,
        ),
      );
    }
    return EmailChange(current: current, pending: account.pendingEmail);
  }

  @override
  Future<EmailChange> requestEmailChange({
    required String userId,
    required String email,
  }) async {
    final status = await readEmailChange(userId);
    final target = email.trim().toLowerCase();
    if (target.isEmpty || _accounts.containsKey(target)) {
      throw const AuthFailure.invalidEmail();
    }
    _accounts[_registrationKey(userId)]!
      ..pendingEmail = target
      ..confirmedAddress = null;
    return EmailChange(current: status.current, pending: target);
  }

  @override
  Future<EmailChange> verifyEmailChange({
    required String userId,
    required EmailChange expected,
    required String email,
    required String code,
  }) async {
    final status = await readEmailChange(userId);
    final account = _accounts[_registrationKey(userId)]!;
    if (!status.matches(expected) ||
        !status.accepts(email) ||
        account.confirmedAddress == email ||
        code != (email == status.current ? validCode : newEmailCode)) {
      throw const AuthFailure.invalidCode();
    }
    if (account.confirmedAddress == null) {
      account.confirmedAddress = email;
      return status;
    }
    completeEmailChange();
    return readEmailChange(userId);
  }

  /// Simulate server completion. The device will discover it on the next read.
  void completeEmailChange() {
    final old = _currentAccountKey()!;
    final account = _accounts[old]!;
    final target = account.pendingEmail!;
    account
      ..email = target
      ..pendingEmail = null
      ..confirmedAddress = null;
    void move<T extends Object>(Map<String, T> map) {
      if (map.containsKey(old)) map[target] = map.remove(old)!;
    }

    move(_accounts);
    move(recordedConsents);
    move(_marketingLedger);
    move(recordedConsentVersions);
  }

  @override
  Future<AppUser> readProfile(String userId) async =>
      _accounts[_registrationKey(userId)]!.toAppUser();

  @override
  Future<AppUser> updateProfile({
    required String userId,
    String? displayName,
    AvatarEdit? avatar,
  }) async {
    final account = _accounts[_registrationKey(userId)]!;
    if (displayName == null && avatar == null) {
      throw const AuthFailure.unexpected('profile');
    }
    if (displayName != null) {
      if (validateDisplayName(displayName) != null) {
        throw const AuthFailure.unexpected('display_name');
      }
      account.displayName = displayName.trim();
    }
    if (avatar != null) account.avatar = avatar.value;
    return account.toAppUser();
  }

  @override
  Future<bool> marketingConsentGranted() async {
    final key = _currentAccountKey();
    if (key == null) return false;
    // Newest decision wins, exactly as the newest ledger row does on the
    // server. Falls back to what sign-up recorded, which is what the real
    // trigger writes for an account nobody has changed since.
    return _marketingLedger[key] ?? false;
  }

  @override
  Future<void> setMarketingConsent({
    required bool granted,
    required String documentVersion,
  }) async {
    final key = _currentAccountKey();
    if (key == null) throw const AuthFailure.invalidCredentials();
    _marketingLedger[key] = granted;
    recordedConsentVersions[key] = documentVersion;
  }

  String? _currentAccountKey() {
    final user = _state.user;
    return user == null ? null : _registrationKey(user.id);
  }

  String? _emailOfCurrentUser() => switch (_state) {
    AuthAuthenticated(:final authenticatedUser) =>
      authenticatedUser.email?.toLowerCase(),
    _ => null,
  };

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
    this.hasAcceptedDocuments = true,
  });

  final String email;
  final String password;
  final String displayName;
  final AccountType accountType;
  final bool isConfirmed;
  final bool hasAcceptedDocuments;
}

class _Account {
  _Account({
    required this.id,
    required this.email,
    required this.password,
    required this.displayName,
    required this.accountType,
    required this.isConfirmed,
    this.phone,
    this.hasAcceptedDocuments = false,
  });

  final String id;

  /// Null for an account created by phone, which is a real state: §1.11
  /// allows signing up with a number and never giving an address.
  String? email;
  String? pendingEmail;
  String? confirmedAddress;

  final String? phone;
  final bool hasAcceptedDocuments;

  /// Null when there is no password to check — phone and Google accounts.
  /// Not final: a password reset replaces it.
  String? password;

  String displayName;
  ProfileAvatar? avatar;
  final AccountType accountType;
  bool isConfirmed;

  AppUser toAppUser() => AppUser(
    id: id,
    avatar: avatar,
    email: email,
    displayName: displayName,
    accountType: accountType,
    isEmailConfirmed: isConfirmed,
  );
}
