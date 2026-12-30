import 'dart:async';
import 'dart:io';

import 'package:citymate/core/auth/session_persistence.dart';
import 'package:citymate/core/config/env_config.dart';
import 'package:citymate/features/auth/data/enabled_providers.dart';
import 'package:citymate/features/auth/data/supabase_auth_error_mapper.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/display_name.dart';
import 'package:citymate/features/auth/domain/email_change.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/auth/domain/second_factor.dart';
import 'package:citymate/features/auth/domain/sign_up_outcome.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

part 'supabase_second_factor.dart';

/// The real identity provider.
///
/// Its whole job is to be a translation layer: Supabase's types and errors
/// go in, the app's own [AppUser], [AuthState] and `AuthFailure` come out.
/// Nothing above the data layer imports `supabase_flutter`, so the provider
/// can be replaced, and so a widget can never reach a refresh token.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(
    this._client, {
    String supabaseUrl = EnvConfig.supabaseUrl,
    SessionPersistence? sessions,
    Stream<Uri>? authLinks,
    void Function()? onLinkFailure,
  }) : _supabaseUrl = supabaseUrl,
       _sessions = sessions,
       _onLinkFailure = onLinkFailure {
    _subscription = _client.auth.onAuthStateChange.listen(
      _onAuthChange,
      onError: (Object _) {
        // An expired link can report an error while the current session
        // is still valid. Only sign-out/session loss makes us a guest.
        if (_client.auth.currentSession == null) _emit(const AuthState.guest());
      },
    );
    _links = authLinks?.listen(
      _handleLink,
      onError: (Object _) => _onLinkFailure?.call(),
    );
    // GoTrue replays its latest event. Wait for that event when a session
    // already exists, because currentSession alone loses recovery intent.
    if (_client.auth.currentSession == null) _emit(const AuthState.guest());
  }

  final sb.SupabaseClient _client;
  final String _supabaseUrl;
  final SessionPersistence? _sessions;
  final void Function()? _onLinkFailure;
  late final StreamSubscription<Uri>? _links;
  Completer<void>? _sessionChange;
  Future<void>? _factorWrite;

  SecondFactorRepository secondFactors(AuthState Function() current) =>
      _SupabaseSecondFactors(this, current);
  Future<void> _consentWrites = Future<void>.value();
  final _controller = StreamController<AuthState>.broadcast();
  late final StreamSubscription<sb.AuthState> _subscription;

  AuthState _state = const AuthState.unknown();

  @override
  AuthState get currentState => _state;

  @override
  Stream<AuthState> authStateChanges() {
    // See FakeAuthRepository for why this is Stream.multi and not async*.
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

  void _onAuthChange(sb.AuthState change) {
    final session = change.session;
    if (session == null) {
      _emit(const AuthState.guest());
      return;
    }

    // Both a verified recovery OTP and a successful PKCE callback emit
    // passwordRecovery. A refresh or unrelated profile edit is not proof
    // that the user has set a password.
    final recovering =
        change.event == sb.AuthChangeEvent.passwordRecovery ||
        (_state.requiresPasswordReset &&
            _state.user?.id == session.user.id &&
            change.event != sb.AuthChangeEvent.signedIn);
    if (recovering) {
      unawaited(_sessions?.removePersistedSession());
    } else if (change.event != sb.AuthChangeEvent.initialSession) {
      unawaited(_sessions?.save(session));
    }
    final pending = _requiresChallenge(session);
    final refreshing =
        (change.event == sb.AuthChangeEvent.tokenRefreshed ||
            change.event == sb.AuthChangeEvent.userUpdated ||
            change.event == sb.AuthChangeEvent.mfaChallengeVerified) &&
        _state.user?.id == session.user.id &&
        _state.requiresPasswordReset == recovering;
    final next = AuthState.authenticated(
      _toAppUser(session.user),
      sessionKey: refreshing ? _state.sessionKey : Object(),
      requiresPasswordReset: recovering,
      requiresSecondFactor: pending,
    );
    // Keep a routine credential refresh from tearing down the current
    // screen or interrupting consent submission. A new sign-in still checks.
    if (refreshing && _state == next) {
      return;
    }
    _emit(next);
  }

  // This is a routing hint only. RLS and RPCs independently check the live
  // session, signed assurance level and verified factors on every request.
  bool _requiresChallenge(sb.Session session) {
    if (!(session.user.factors?.any(
          (f) => f.status == sb.FactorStatus.verified,
        ) ??
        false)) {
      return false;
    }
    try {
      return _client.auth.mfa.getAuthenticatorAssuranceLevel().currentLevel !=
          sb.AuthenticatorAssuranceLevels.aal2;
    } on Object {
      return true;
    }
  }

  AppUser _toAppUser(sb.User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return AppUser(
      id: user.id,
      email: user.email,
      // These are provisional. Settings reads the authoritative profile
      // separately, so a failed profile request cannot block sign-in.
      displayName: switch (metadata['display_name']) {
        final String name when name.trim().isNotEmpty => name.trim(),
        _ => user.email?.split('@').first ?? 'Kullanıcı',
      },
      accountType: AccountType.fromWire(metadata['account_type']?.toString()),
      isEmailConfirmed: user.emailConfirmedAt != null,
    );
  }

  @override
  Future<SignUpOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required AccountType accountType,
    required ConsentDecisions consents,
  }) async {
    return _changeSession(() async {
      final response = await _client.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'display_name': displayName.trim(),
          'account_type': accountType.wireValue,
        },
      );
      await _recordFormDecision(response.session, consents, email: email);

      // A session here means the project has email confirmation switched
      // off and the account is live already. No session means a code is on
      // its way and the address cannot be used until it arrives.
      return response.session == null
          ? SignUpOutcome.verificationRequired
          : SignUpOutcome.signedIn;
    });
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _changeSession(() async {
      final response = await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = response.user;
      if (user == null) throw const AuthFailure.invalidCredentials();
      return _toAppUser(user);
    });
  }

  @override
  Future<void> resendConfirmationEmail(String email) => _guard(
    () => _client.auth.resend(type: sb.OtpType.signup, email: email.trim()),
  );

  @override
  Future<AppUser> verifyEmailCode({
    required String email,
    required String code,
    ConsentDecisions? consents,
  }) => _changeSession(() async {
    final response = await _client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      // `signup` rather than `email`: this is the code from the account
      // confirmation, and using the wrong type is rejected by the server
      // even when the digits are right.
      type: sb.OtpType.signup,
    );
    final user = response.user;
    if (user == null) throw const AuthFailure.invalidCode();
    await _recordFormDecision(response.session, consents, email: email);
    return _toAppUser(user);
  });

  @override
  Future<void> startPhoneVerification({
    required String phone,
    String? displayName,
  }) => _guard(() async {
    await _client.auth.signInWithOtp(
      phone: phone,
      // Read by the handle_new_user trigger, and only when the account is
      // actually created — an existing user's name is not overwritten by
      // someone signing in again.
      data: {
        if (displayName != null && displayName.trim().isNotEmpty)
          'display_name': displayName.trim(),
      },
    );
  });

  @override
  Future<AppUser> verifyPhoneCode({
    required String phone,
    required String code,
    ConsentDecisions? consents,
  }) => _changeSession(() async {
    final response = await _client.auth.verifyOTP(
      phone: phone,
      token: code.trim(),
      type: sb.OtpType.sms,
    );
    final user = response.user;
    if (user == null) throw const AuthFailure.invalidCode();
    await _recordFormDecision(response.session, consents, phone: phone);
    return _toAppUser(user);
  });

  @override
  Future<void> signInWithGoogle() => _social(sb.OAuthProvider.google, 'Google');

  @override
  Future<void> signInWithApple() => _social(sb.OAuthProvider.apple, 'Apple');

  Future<void> _social(sb.OAuthProvider provider, String label) =>
      _guard(() async {
        final providers = await enabledProviders(
          _supabaseUrl,
          _client.auth.headers['apikey']!,
        );
        if (!providers.contains(provider.name)) {
          throw AuthFailure.providerUnavailable(label);
        }
        if (_client.auth.currentUser != null || _sessionChange != null) {
          throw const AuthFailure.invalidCredentials();
        }
        // Launch only. The normal PKCE login callback installs the session
        // and registration still verifies the user's document choices.
        final opened = await _client.auth.signInWithOAuth(
          provider,
          redirectTo: _oauthRedirect,
          authScreenLaunchMode: sb.LaunchMode.externalApplication,
        );
        if (!opened) throw AuthFailure.providerUnavailable(label);
      });

  /// The custom scheme registered for OAuth and password recovery. Must match
  /// the intent filter in AndroidManifest.xml and the redirect URL allowed
  /// in the Supabase dashboard.
  static const _oauthRedirect = 'io.citymate.app://login-callback/';

  // The callback supplies one PKCE code, never a session or its purpose.
  // GoTrue derives recovery vs. OAuth from the locally stored verifier.
  Future<void> _handleLink(Uri uri) async {
    if (_sessionChange != null ||
        _state.requiresSecondFactor ||
        _state.requiresPasswordReset) {
      return;
    }
    final callback = Uri.parse(_oauthRedirect);
    if (uri.scheme != callback.scheme ||
        uri.authority != callback.authority ||
        uri.path != callback.path) {
      return;
    }
    try {
      final parameters = uri.queryParametersAll;
      final codes = parameters['code'];
      if (parameters.length != 1 ||
          codes == null ||
          codes.length != 1 ||
          codes.single.trim().isEmpty ||
          uri.fragment.isNotEmpty) {
        _onLinkFailure?.call();
        return;
      }
      await _changeSession(
        () => _client.auth.exchangeCodeForSession(codes.single),
      );
    } on Object {
      _onLinkFailure?.call();
    }
  }

  @override
  Future<bool> isEmailRegistered(String email) => _guard(() async {
    // See the email_lookup migration for why this endpoint exists at all
    // and what keeps it as narrow as it can be.
    final answer = await _client.rpc<bool>(
      'email_registered',
      params: {'candidate': email.trim()},
    );
    return answer;
  });

  @override
  Future<void> sendPasswordReset(String email) => _guard(
    () => _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: _oauthRedirect,
    ),
  );

  @override
  Future<void> verifyPasswordResetCode({
    required String email,
    required String code,
  }) => _changeSession(() async {
    final response = await _client.auth.verifyOTP(
      email: email.trim(),
      token: code.trim(),
      // `recovery`, not `signup`: same six digits, different endpoint, and
      // the server rejects a correct code checked against the wrong one.
      type: sb.OtpType.recovery,
    );
    if (response.session == null) throw const AuthFailure.invalidCode();
  });

  sb.GoTrueClient _isolatedVerifier() => sb.GoTrueClient(
    url: '$_supabaseUrl/auth/v1',
    autoRefreshToken: false,
    headers: {'apikey': _client.auth.headers['apikey']!},
  );

  Future<void> _closeVerifier(sb.GoTrueClient verifier) async {
    try {
      if (verifier.currentSession != null) {
        // Never revoke the user's primary session during proof cleanup.
        await verifier.signOut().timeout(const Duration(seconds: 3));
      }
    } on Object {
      // A lost logout response must not mask a verification result.
    } finally {
      verifier.dispose();
    }
  }

  @override
  Future<void> changePassword({
    required String userId,
    required String currentPassword,
    required String newPassword,
  }) => _changeSession(() async {
    _checkSession(userId);
    if (currentPassword == newPassword ||
        !PasswordPolicy.isAcceptable(newPassword)) {
      throw const AuthFailure.weakPassword();
    }
    final auth = _client.auth;
    final owner = auth.currentUser!;
    final key = _state.sessionKey;
    final email = owner.emailConfirmedAt == null ? null : owner.email;
    final phone = owner.phoneConfirmedAt == null ? null : owner.phone;
    if (currentPassword.isEmpty ||
        ((email ?? '').isEmpty && (phone ?? '').isEmpty)) {
      throw const AuthFailure.invalidCredentials();
    }
    // Auth may exempt an OTP/OAuth session from current_password. Always
    // require an independent proof, even if a project is misconfigured.
    final verifier = _isolatedVerifier();
    final useEmail = email != null && email.isNotEmpty;
    // The timeout stops this flow, not the HTTP request. Bind cleanup to
    // its actual completion so even a late session is signed out locally.
    final proof = await verifier
        .signInWithPassword(
          email: useEmail ? email : null,
          phone: useEmail ? null : phone,
          password: currentPassword,
        )
        .whenComplete(() => _closeVerifier(verifier))
        .timeout(const Duration(seconds: 12));
    if (proof.session?.user.id != userId) {
      throw const AuthFailure.invalidCredentials();
    }
    _checkSession(userId);
    if (!identical(key, _state.sessionKey)) {
      throw const AuthFailure.invalidCredentials();
    }
    final result = await auth.updateUser(
      _PasswordUpdate(currentPassword, newPassword),
    );
    _checkSession(userId);
    if (result.user?.id != userId || !identical(key, _state.sessionKey)) {
      throw const AuthFailure.invalidCredentials();
    }
  });

  @override
  Future<void> updatePassword(String newPassword) => _changeSession(() async {
    final before = _client.auth.currentSession;
    if (before == null || _state.requiresSecondFactor) {
      throw const AuthFailure.invalidCredentials();
    }
    await _client.auth.updateUser(sb.UserAttributes(password: newPassword));
    final session = _client.auth.currentSession;
    if (session == null || session.user.id != before.user.id) {
      throw const AuthFailure.invalidCredentials();
    }
    if (_state.requiresPasswordReset) {
      unawaited(_sessions?.save(session));
      _emit(AuthState.authenticated(_toAppUser(session.user)));
    }
  });

  @override
  Future<void> deleteAccount() => _changeSession(() async {
    final original = _state;
    final userId = original.user?.id;
    if (userId == null) throw const AuthFailure.invalidCredentials();
    _checkSession(userId);
    // The function checks auth.uid() itself and deletes only that row; the
    // client cannot name a victim. See the account_deletion migration.
    //
    // Provider-agnostic by construction: it deletes from auth.users, which
    // is where every account lives whatever it signed in with, and GoTrue's
    // own foreign keys cascade the identities, sessions and refresh tokens
    // away with it. There is nothing here for a Google account to miss.
    await _client.rpc<void>('delete_own_account');
    // Never apply cleanup to a session established while the RPC ran.
    if (!identical(_state, original) ||
        _client.auth.currentUser?.id != userId) {
      return;
    }

    // **Everything past this line is tidying up, and tidying up may not
    // fail the operation.** The account is gone the moment the call above
    // returns; letting a later error propagate would report a completed,
    // irreversible deletion as a failure, leave the user on the account
    // screen looking at their own name, and invite them to press the button
    // again. That is the worst possible thing to be wrong about.
    //
    // Local scope, not global: the sessions were cascaded away server-side
    // by the delete itself, so a global revocation has nothing left to
    // revoke — it is one more request that can fail for no benefit. gotrue
    // drops the local session before it makes any request at all, so the
    // app is signed out even if this throws.
    try {
      await _client.auth.signOut();
    } on Object {
      // Deliberately swallowed. See above: nothing here can bring the
      // account back, so nothing here is worth telling the user about.
    }
  });

  @override
  Future<void> signOut({bool allDevices = false}) => _guard(() async {
    // MFA verification installs its session in GoTrue. A concurrent logout
    // must be the last operation, never the one overwritten by that response.
    final pending = _factorWrite;
    if (pending != null) {
      final owner = _state.sessionKey;
      await pending;
      if (!identical(owner, _state.sessionKey)) return;
    }
    await _client.auth.signOut(
      scope: allDevices ? sb.SignOutScope.global : sb.SignOutScope.local,
    );
  });

  Future<void> _recordFormDecision(
    sb.Session? session,
    ConsentDecisions? decision, {
    String? email,
    String? phone,
  }) async {
    if (session == null || decision == null || !decision.accepted) return;
    final user = session.user;
    if (email != null &&
        user.email?.toLowerCase() != email.trim().toLowerCase()) {
      return;
    }
    if (phone != null &&
        user.phone?.replaceFirst(RegExp(r'^\+'), '') !=
            phone.replaceFirst(RegExp(r'^\+'), '')) {
      return;
    }
    try {
      await acceptRegistration(userId: user.id, decision: decision);
    } on AuthFailure {
      // The OTP was valid and is now spent. The registration check reads
      // back server truth and offers consent again if the write was lost.
    }
  }

  void _checkSession(String userId) {
    if (_state.requiresSecondFactor ||
        _client.auth.currentUser?.id != userId ||
        _state.requiresPasswordReset) {
      throw const AuthFailure.invalidCredentials();
    }
  }

  Future<RegistrationStatus> _registrationRpc(
    String name,
    String userId,
    Map<String, dynamic> params,
  ) async {
    _checkSession(userId);
    final result = await _client
        .rpc<String>(name, params: params)
        .timeout(const Duration(seconds: 12));
    _checkSession(userId);
    return switch (result) {
      'accepted' => RegistrationStatus.accepted,
      'required' => RegistrationStatus.required,
      'outdated' => RegistrationStatus.outdated,
      _ => throw const AuthFailure.unexpected('registration'),
    };
  }

  @override
  Future<RegistrationStatus> registrationStatus(String userId) =>
      _guard(() async {
        // GoTrue may emit signedIn before verifyOTP returns. Do not ask twice
        // or display the form while its original decision is still saving.
        await _sessionChange?.future;
        return _registrationRpc('registration_consent_status', userId, {
          'p_version': LegalDocuments.currentVersion,
        });
      });

  @override
  Future<RegistrationStatus> acceptRegistration({
    required String userId,
    required ConsentDecisions decision,
  }) => _guard(() async {
    if (!decision.accepted) throw const AuthFailure.invalidCredentials();
    if (decision.documentVersion != LegalDocuments.currentVersion) {
      return RegistrationStatus.outdated;
    }
    return _registrationRpc('accept_registration_consents', userId, {
      'p_expected_user_id': userId,
      'p_version': decision.documentVersion,
      'p_accepted': decision.accepted,
    });
  });

  EmailChange _addresses(String id, sb.User? user) {
    _checkSession(id);
    final current = user?.email;
    if (user == null ||
        user.id != id ||
        user.emailConfirmedAt == null ||
        current == null ||
        current.isEmpty) {
      throw const AuthFailure.invalidCredentials();
    }
    final pending = user.newEmail;
    return EmailChange(
      current: current,
      pending: pending == '' ? null : pending,
    );
  }

  @override
  Future<EmailChange> readEmailChange(String userId) => _guard(() async {
    final auth = _client.auth;
    final session = auth.currentSession;
    final previous = _addresses(userId, session?.user);
    final result = await auth.getUser().timeout(const Duration(seconds: 12));
    if (!identical(auth.currentSession, session)) {
      throw const AuthFailure.invalidCredentials();
    }
    final latest = _addresses(userId, result.user);
    if (previous.current == latest.current) return latest;

    // getUser does not change the local session. Refresh only after Auth
    // confirms the change, and check the installed session: GoTrue can
    // return a discarded refresh response after another sign-in.
    return _changeSession(() => _refreshEmail(userId, latest));
  });

  Future<EmailChange> _refreshEmail(String userId, EmailChange latest) async {
    final auth = _client.auth;
    final refreshed = await auth.refreshSession();
    final active = _addresses(userId, auth.currentUser);
    if (!identical(auth.currentSession, refreshed.session) ||
        !active.matches(latest)) {
      throw const AuthFailure.invalidCredentials();
    }
    return active;
  }

  @override
  Future<EmailChange> verifyEmailChange({
    required String userId,
    required EmailChange expected,
    required String email,
    required String code,
  }) => _changeSession(() async {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code) || !expected.accepts(email)) {
      throw const AuthFailure.invalidCode();
    }
    final auth = _client.auth;
    final session = auth.currentSession;
    final key = _state.sessionKey;
    void checkOwner() {
      if (!identical(session, auth.currentSession) ||
          !identical(key, _state.sessionKey) ||
          _addresses(userId, auth.currentUser).current != expected.current) {
        throw const AuthFailure.invalidCredentials();
      }
    }

    checkOwner();
    // A second device may have replaced the pending address since the
    // sheet opened. Never submit an OTP for an outdated address pair.
    final latest = _addresses(userId, (await auth.getUser()).user);
    checkOwner();
    if (!latest.matches(expected)) {
      throw const AuthFailure.unexpected('email_change');
    }

    // verifyOTP installs the session before returning. Keep that side
    // effect away from the main client, its listeners and secure storage.
    final verifier = _isolatedVerifier();
    try {
      final response = await verifier.verifyOTP(
        type: sb.OtpType.emailChange,
        email: email,
        token: code,
      );
      checkOwner();
      // GoTrue issues no session on the first valid code.
      if (response.session == null) return latest;
      final verified = _addresses(userId, response.session!.user);
      if (verified.current != expected.pending || verified.pending != null) {
        throw const AuthFailure.invalidCredentials();
      }
      return await _refreshEmail(userId, verified);
    } finally {
      await _closeVerifier(verifier);
    }
  });

  @override
  Future<EmailChange> requestEmailChange({
    required String userId,
    required String email,
  }) => _changeSession(() async {
    final auth = _client.auth;
    final key = _state.sessionKey;
    final before = _addresses(userId, auth.currentUser);
    final target = email.trim().toLowerCase();
    if (target.isEmpty || target == before.current.toLowerCase()) {
      throw const AuthFailure.invalidEmail();
    }
    // This call mutates GoTrue's current session on return. Keep the
    // mutation lock until completion, even if the form stops waiting.
    final result = await auth.updateUser(sb.UserAttributes(email: target));
    final updated = _addresses(userId, result.user);
    if (!identical(key, _state.sessionKey) ||
        updated.current != before.current ||
        updated.pending != target ||
        auth.currentUser?.newEmail != target) {
      throw const AuthFailure.unexpected('email_change');
    }
    return updated;
  });

  @override
  Future<AppUser> readProfile(String userId) => _profile(userId);

  @override
  Future<AppUser> updateProfile({
    required String userId,
    String? displayName,
    AvatarEdit? avatar,
  }) async {
    if (displayName != null && validateDisplayName(displayName) != null) {
      throw const AuthFailure.unexpected('display_name');
    }
    if (displayName == null && avatar == null) {
      throw const AuthFailure.unexpected('profile');
    }
    return _profile(userId, {
      if (displayName != null) 'display_name': displayName.trim(),
      if (avatar != null) 'avatar_rgb': avatar.value?.encoded,
    });
  }

  Future<AppUser> _profile(String userId, [Map<String, String?>? edits]) =>
      _guard(() async {
        _checkSession(userId);
        const columns = 'id,display_name,account_type,avatar_rgb';
        final profiles = _client.from('profiles');
        final query = edits == null
            ? profiles.select(columns).eq('id', userId)
            : profiles.update(edits).eq('id', userId).select(columns);
        // A filtered-out update is a failure even when the HTTP status is 2xx.
        final row = await query.single().timeout(const Duration(seconds: 12));
        _checkSession(userId);
        if (row['id'] != userId ||
            row['display_name'] is! String ||
            row['account_type'] is! String) {
          throw const AuthFailure.unexpected('profile');
        }
        final user = _client.auth.currentUser!;
        final photo = row['avatar_rgb'] as String?;
        return AppUser(
          id: userId,
          avatar: photo == null ? null : ProfileAvatar(photo),
          email: user.email,
          isEmailConfirmed: user.emailConfirmedAt != null,
          displayName: row['display_name'] as String,
          accountType: AccountType.fromWire(row['account_type'] as String),
        );
      });

  @override
  Future<bool> marketingConsentGranted() => _guard(() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return false;

    // A reopened settings screen must see decisions still being saved.
    await _consentWrites;
    if (_client.auth.currentUser?.id != userId) return false;

    // Legacy timestamps can tie or be in the future. The server-generated
    // identity keeps a later withdrawal ahead of an earlier grant.
    final row = await _client
        .from('user_consents')
        .select('granted')
        .eq('user_id', userId)
        .eq('consent_type', 'marketing')
        .order('id', ascending: false)
        .limit(1)
        .maybeSingle();

    return (row?['granted'] as bool?) ?? false;
  });

  @override
  Future<void> setMarketingConsent({
    required bool granted,
    required String documentVersion,
  }) {
    final userId = _client.auth.currentUser?.id;
    final previous = _consentWrites;
    final write = _guard(() async {
      await previous;
      if (userId == null || _client.auth.currentUser?.id != userId) {
        throw const AuthFailure.invalidCredentials();
      }
      await _client.from('user_consents').insert({
        'user_id': userId,
        'consent_type': 'marketing',
        'granted': granted,
        'document_version': documentVersion,
      });
    });
    // Report a failure to its caller without blocking a later withdrawal.
    _consentWrites = write.onError<AuthFailure>((_, _) {});
    return write;
  }

  @override
  Future<void> resolveStoredSession() async {
    if (!_state.isResolved) {
      await authStateChanges().firstWhere((state) => state.isResolved);
    }
  }

  @override
  Future<void> dispose() async {
    await _links?.cancel();
    await _subscription.cancel();
    await _controller.close();
  }

  // GoTrue applies password changes to its current session. Do not let
  // a concurrent code exchange or sign-in replace it under an active request.
  Future<T> _changeSession<T>(Future<T> Function() action) async {
    if (_sessionChange != null) throw const AuthFailure.rateLimited();
    _sessionChange = Completer<void>();
    try {
      return await _guard(action);
    } finally {
      _sessionChange!.complete();
      _sessionChange = null;
    }
  }

  /// Runs [action] and converts anything it throws into an `AuthFailure`.
  ///
  /// Every public method goes through here so no Supabase or socket
  /// exception can escape the data layer — a `PostgrestException` reaching
  /// a widget would both break the sealed-failure guarantee and risk
  /// putting server detail in front of a user. The translation itself
  /// lives in supabase_auth_error_mapper.dart, where it can be tested
  /// against every code the service is known to emit.
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Object catch (error) {
      throw mapAuthError(error);
    }
  }
}

/// gotrue 2.26 does not yet expose the current_password parameter. Keep
/// this additional field confined to the authenticated password update.
class _PasswordUpdate extends sb.UserAttributes {
  _PasswordUpdate(this._current, String next) : super(password: next);

  final String _current;

  @override
  Map<String, dynamic> toJson() => {
    ...super.toJson(),
    'current_password': _current,
  };
}
