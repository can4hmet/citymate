import 'dart:async';

import 'package:citymate/features/auth/data/supabase_auth_error_mapper.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:citymate/features/auth/domain/auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// The real identity provider.
///
/// Its whole job is to be a translation layer: Supabase's types and errors
/// go in, the app's own [AppUser], [AuthState] and `AuthFailure` come out.
/// Nothing above the data layer imports `supabase_flutter`, so the provider
/// can be replaced, and so a widget can never reach a refresh token.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client) {
    _subscription = _client.auth.onAuthStateChange.listen(
      (data) => _emit(_stateFromSession(data.session)),
      onError: (Object _) => _emit(const AuthState.guest()),
    );
    // supabase_flutter restores a stored session during initialize(), so by
    // the time this object exists the answer is already known.
    _emit(_stateFromSession(_client.auth.currentSession));
  }

  final sb.SupabaseClient _client;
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

  AuthState _stateFromSession(sb.Session? session) {
    final user = session?.user;
    if (user == null) return const AuthState.guest();
    return AuthState.authenticated(_toAppUser(user));
  }

  AppUser _toAppUser(sb.User user) {
    final metadata = user.userMetadata ?? const <String, dynamic>{};
    return AppUser(
      id: user.id,
      email: user.email,
      // The profiles row is the record of truth for these, but it is not
      // loaded here: sign-in must not depend on a second round trip that
      // could fail and strand a valid session. The metadata copy written
      // at sign-up is enough to render, and the profile is read later.
      displayName: switch (metadata['display_name']) {
        final String name when name.trim().isNotEmpty => name.trim(),
        _ => user.email?.split('@').first ?? 'Kullanıcı',
      },
      accountType: AccountType.fromWire(metadata['account_type'] as String?),
      isEmailConfirmed: user.emailConfirmedAt != null,
    );
  }

  @override
  Future<void> signUpWithEmail({
    required String email,
    required String password,
    required String displayName,
    required AccountType accountType,
    required ConsentDecisions consents,
  }) async {
    await _guard(() async {
      await _client.auth.signUp(
        email: email.trim(),
        password: password,
        // Read by the handle_new_user trigger, which writes both the
        // profile row and the consent ledger. The trigger does it, not the
        // client: there is no session until the address is confirmed, so
        // an authenticated insert is impossible here, and deferring the
        // record to first sign-in would date the consent wrongly.
        data: {
          'display_name': displayName.trim(),
          'account_type': accountType.wireValue,
          ...consents.toMetadata(),
        },
      );
    });
  }

  @override
  Future<AppUser> signInWithEmail({
    required String email,
    required String password,
  }) async {
    return _guard(() async {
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
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _client.auth.resetPasswordForEmail(email.trim()));

  @override
  Future<void> signOut() => _guard(() => _client.auth.signOut());

  @override
  Future<void> resolveStoredSession() async {
    // Nothing to do: supabase_flutter reads and refreshes the stored
    // session during Supabase.initialize(), which bootstrap awaits before
    // this object is built. The constructor has already published the
    // result. The method exists so the interface has one start-up story
    // and the router does not care which implementation is behind it.
    if (_state is AuthUnknown) {
      _emit(_stateFromSession(_client.auth.currentSession));
    }
  }

  @override
  Future<void> dispose() async {
    await _subscription.cancel();
    await _controller.close();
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
