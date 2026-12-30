import 'dart:async';

import 'package:citymate/core/auth/secure_session_storage.dart';
import 'package:citymate/core/auth/session_persistence.dart';
import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

class _Client extends Fake implements sb.SupabaseClient {
  @override
  final _Auth auth = _Auth();
}

class _Mfa extends Fake implements sb.GoTrueMFAApi {
  bool verified = false;

  @override
  sb.AuthMFAGetAuthenticatorAssuranceLevelResponse
  getAuthenticatorAssuranceLevel() =>
      sb.AuthMFAGetAuthenticatorAssuranceLevelResponse(
        currentLevel: verified
            ? sb.AuthenticatorAssuranceLevels.aal2
            : sb.AuthenticatorAssuranceLevels.aal1,
        nextLevel: sb.AuthenticatorAssuranceLevels.aal2,
        currentAuthenticationMethods: const [],
      );
}

class _Auth extends Fake implements sb.GoTrueClient {
  @override
  final _Mfa mfa = _Mfa();
  bool paired = false;

  final events = StreamController<sb.AuthState>.broadcast(sync: true);
  String? callback;
  bool rejectUpdate = false;
  Completer<void>? pendingUpdate;
  final exchanged = <String>[];

  @override
  Future<sb.AuthSessionUrlResponse> exchangeCodeForSession(
    String authCode,
  ) async {
    exchanged.add(authCode);
    if (authCode == 'expired') throw const sb.AuthException('expired');
    emit(sb.AuthChangeEvent.passwordRecovery);
    return sb.AuthSessionUrlResponse(
      session: currentSession!,
      redirectType: 'passwordRecovery',
    );
  }

  @override
  sb.Session? currentSession;

  @override
  Stream<sb.AuthState> get onAuthStateChange => events.stream;

  void emit(sb.AuthChangeEvent event, {String id = 'one'}) {
    currentSession = event == sb.AuthChangeEvent.signedOut
        ? null
        : sb.Session(
            accessToken: 'test',
            tokenType: 'bearer',
            user: sb.User(
              id: id,
              factors: [
                if (paired)
                  sb.Factor(
                    id: 'otp',
                    friendlyName: 'CityMate',
                    factorType: sb.FactorType.totp,
                    status: sb.FactorStatus.verified,
                    createdAt: DateTime.utc(2026),
                    updatedAt: DateTime.utc(2026),
                  ),
              ],
              appMetadata: const {},
              userMetadata: const {},
              aud: 'authenticated',
              createdAt: '2026-01-01',
            ),
          );
    events.add(sb.AuthState(event, currentSession));
  }

  @override
  Future<void> resetPasswordForEmail(
    String email, {
    String? redirectTo,
    String? captchaToken,
  }) async {
    callback = redirectTo;
  }

  @override
  Future<sb.UserResponse> updateUser(
    sb.UserAttributes attributes, {
    String? emailRedirectTo,
  }) async {
    await pendingUpdate?.future;
    if (rejectUpdate) throw TimeoutException('offline');
    emit(sb.AuthChangeEvent.userUpdated);
    return sb.UserResponse.fromJson(currentSession!.user.toJson());
  }
}

void main() {
  late _Auth auth;
  late SupabaseAuthRepository repository;
  late SessionPersistence sessions;
  late StreamController<Uri> links;
  late int failures;

  setUp(() {
    final client = _Client();
    auth = client.auth;
    FlutterSecureStorage.setMockInitialValues({});
    sessions = SessionPersistence(const SecureSessionStorage());
    failures = 0;
    links = StreamController<Uri>.broadcast(sync: true);
    repository = SupabaseAuthRepository(
      client,
      sessions: sessions,
      authLinks: links.stream,
      onLinkFailure: () => failures++,
    );
  });

  tearDown(() async {
    await repository.dispose();
    await auth.events.close();
    await links.close();
  });

  test('verified factors gate sign-in, cached sessions and refresh', () {
    auth.paired = true;
    for (final event in [
      sb.AuthChangeEvent.initialSession,
      sb.AuthChangeEvent.signedIn,
      sb.AuthChangeEvent.tokenRefreshed,
      sb.AuthChangeEvent.userUpdated,
    ]) {
      auth.emit(event);
      expect(repository.currentState.requiresSecondFactor, isTrue);
    }
    final key = repository.currentState.sessionKey;
    auth.mfa.verified = true;
    auth.emit(sb.AuthChangeEvent.mfaChallengeVerified);
    expect(repository.currentState.requiresSecondFactor, isFalse);
    expect(repository.currentState.sessionKey, same(key));
  });

  test(
    'recovery remains transient until second factor then password reset',
    () async {
      auth
        ..paired = true
        ..emit(sb.AuthChangeEvent.passwordRecovery);
      expect(repository.currentState.requiresSecondFactor, isTrue);
      await expectLater(
        repository.updatePassword('Example123!'),
        throwsA(isA<AuthFailure>()),
      );
      auth.mfa.verified = true;
      auth.emit(sb.AuthChangeEvent.mfaChallengeVerified);
      expect(repository.currentState.requiresSecondFactor, isFalse);
      expect(repository.currentState.requiresPasswordReset, isTrue);
      expect(await sessions.hasAccessToken(), isFalse);
      await repository.updatePassword('Example123!');
      expect(repository.currentState.requiresPasswordReset, isFalse);
      expect(await sessions.hasAccessToken(), isTrue);
    },
  );

  test('the reset email returns to the registered mobile callback', () async {
    await repository.sendPasswordReset('test@example.com');
    expect(auth.callback, 'io.citymate.app://login-callback/');
  });

  test(
    'token refresh does not restart registration in the same session',
    () async {
      auth.emit(sb.AuthChangeEvent.signedIn);
      final states = <String?>[];
      final subscription = repository.authStateChanges().listen(
        (state) => states.add(state.user?.id),
      );
      addTearDown(subscription.cancel);
      auth
        ..emit(sb.AuthChangeEvent.tokenRefreshed)
        ..emit(sb.AuthChangeEvent.userUpdated)
        ..emit(sb.AuthChangeEvent.signedIn)
        ..emit(sb.AuthChangeEvent.tokenRefreshed, id: 'two');
      await Future<void>.delayed(Duration.zero);
      expect(states, ['one', 'one', 'two']);
    },
  );

  test('a rejected link cannot sign out a valid session', () {
    auth.emit(sb.AuthChangeEvent.signedIn);
    auth.events.addError(const sb.AuthException('invalid link'));
    expect(repository.currentState.isAuthenticated, isTrue);
  });

  test('only a successful password change releases recovery after a refresh '
      'or an unrelated user update', () async {
    auth.emit(sb.AuthChangeEvent.signedIn);
    expect(await sessions.hasAccessToken(), isTrue);
    auth.emit(sb.AuthChangeEvent.passwordRecovery);
    await sessions.persistSession('automatic SDK write');
    expect(repository.currentState.requiresPasswordReset, isTrue);
    expect(await sessions.hasAccessToken(), isFalse);

    auth
      ..emit(sb.AuthChangeEvent.tokenRefreshed)
      ..emit(sb.AuthChangeEvent.userUpdated);
    auth.events.addError(const sb.AuthException('invalid link'));
    auth.rejectUpdate = true;
    await expectLater(
      repository.updatePassword('Example2026'),
      throwsA(isA<NetworkFailure>()),
    );
    expect(repository.currentState.requiresPasswordReset, isTrue);
    expect(await sessions.accessToken(), isNull);

    auth.rejectUpdate = false;
    await repository.updatePassword('Example2026');
    expect(repository.currentState.requiresPasswordReset, isFalse);
    expect(repository.currentState.isAuthenticated, isTrue);
    expect(await sessions.hasAccessToken(), isTrue);
  });

  test(
    'a previous login cannot overwrite recovery, including on restart',
    () async {
      auth
        ..emit(sb.AuthChangeEvent.signedIn)
        ..emit(sb.AuthChangeEvent.passwordRecovery)
        ..emit(sb.AuthChangeEvent.tokenRefreshed);
      expect(await sessions.hasAccessToken(), isFalse);
      const restored = SecureSessionStorage();
      expect(await restored.accessToken(), isNull);
      auth.emit(sb.AuthChangeEvent.signedOut);
      expect(repository.currentState.requiresPasswordReset, isFalse);
      auth.emit(sb.AuthChangeEvent.signedIn);
      expect(repository.currentState.requiresPasswordReset, isFalse);
      expect(await sessions.hasAccessToken(), isTrue);
      await sessions.removePersistedSession();
      expect(await restored.hasAccessToken(), isFalse);
    },
  );

  test('another user never inherits recovery state', () async {
    auth
      ..emit(sb.AuthChangeEvent.passwordRecovery)
      ..emit(sb.AuthChangeEvent.signedIn, id: 'two');
    expect(repository.currentState.user?.id, 'two');
    expect(repository.currentState.requiresPasswordReset, isFalse);
    expect(await sessions.hasAccessToken(), isTrue);
  });

  test('a recovery callback received before the router is never exposed as '
      'a normal login while waiting for the replay', () async {
    final cold = _Client();
    addTearDown(cold.auth.events.close);
    cold.auth.emit(sb.AuthChangeEvent.passwordRecovery);
    final lateRepository = SupabaseAuthRepository(cold, sessions: sessions);
    addTearDown(lateRepository.dispose);
    expect(lateRepository.currentState.isResolved, isFalse);
    final resolved = lateRepository.resolveStoredSession();
    cold.auth.emit(sb.AuthChangeEvent.passwordRecovery);
    await resolved;
    expect(lateRepository.currentState.requiresPasswordReset, isTrue);
    expect(await sessions.hasAccessToken(), isFalse);
  });

  test(
    'a PKCE verifier survives restart separately from login credentials',
    () async {
      const secure = SecureSessionStorage();
      const key = 'test-code-verifier';
      await secure.setItem(key: key, value: 'temporary');
      await sessions.removePersistedSession();
      expect(await sessions.hasAccessToken(), isFalse);
      const restored = SecureSessionStorage();
      expect(await restored.getItem(key: key), 'temporary');
      await restored.removeItem(key: key);
      expect(await secure.getItem(key: key), isNull);
    },
  );

  const callback = 'io.citymate.app://login-callback/';
  test('only one code on the exact mobile callback reaches GoTrue', () async {
    for (final value in [
      'https://example.com/?code=test',
      'io.citymate.app://unexpected/?code=test',
      'io.citymate.app://login-callback/other?code=test',
      'io.citymate.app://login-callback/linked?code=test',
      '$callback?code=',
      '$callback?code=one&code=two',
      '$callback?code=one&extra=value',
      '$callback?code=one#fragment',
      '$callback?code=%FF',
      '$callback#access_token=test',
    ]) {
      links.add(Uri.parse(value));
    }
    expect(auth.exchanged, isEmpty);
    expect(repository.currentState.isAuthenticated, isFalse);
    links.add(Uri.parse('$callback?code=accepted'));
    await Future<void>.delayed(Duration.zero);
    expect(auth.exchanged, ['accepted']);
    expect(repository.currentState.requiresPasswordReset, isTrue);
  });

  test(
    'an expired callback is reported once and leaves the session alone',
    () async {
      auth.emit(sb.AuthChangeEvent.signedIn);
      links.add(Uri.parse('$callback?code=expired'));
      await Future<void>.delayed(Duration.zero);
      expect(failures, 1);
      expect(repository.currentState.isAuthenticated, isTrue);
      expect(repository.currentState.requiresPasswordReset, isFalse);
    },
  );

  test(
    'a callback cannot swap accounts while a password is being changed',
    () async {
      auth
        ..emit(sb.AuthChangeEvent.signedIn)
        ..pendingUpdate = Completer<void>();
      final updated = repository.updatePassword('Example2026');
      links.add(Uri.parse('$callback?code=late'));
      auth.pendingUpdate!.complete();
      await updated;
      expect(auth.exchanged, isEmpty);
      expect(repository.currentState.requiresPasswordReset, isFalse);
    },
  );
}
