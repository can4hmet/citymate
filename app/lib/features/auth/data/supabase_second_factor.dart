part of 'supabase_auth_repository.dart';

class _SupabaseSecondFactors implements SecondFactorRepository {
  _SupabaseSecondFactors(this._owner, this._current);

  final SupabaseAuthRepository _owner;
  final AuthState Function() _current;
  sb.GoTrueClient get _auth => _owner._client.auth;
  static const _timeout = Duration(seconds: 12);

  void _check(Object key, {bool manage = false}) {
    final state = _current();
    if (!identical(key, state.sessionKey) ||
        !identical(key, _owner._state.sessionKey) ||
        state.user == null ||
        state.user!.id != _auth.currentUser?.id ||
        (manage &&
            (state.requiresPasswordReset ||
                state.needsRegistration ||
                state.requiresSecondFactor ||
                _owner._state.requiresSecondFactor))) {
      throw SecondFactorFailure.denied;
    }
  }

  Future<T> _run<T>(
    Object key,
    Future<T> Function() work, {
    bool write = false,
  }) async {
    _check(key);
    if (write && _owner._sessionChange != null) throw SecondFactorFailure.busy;
    final lock = write ? Completer<void>() : null;
    if (lock != null) {
      _owner._sessionChange = lock;
      _owner._factorWrite = lock.future;
    }
    try {
      final result = await work();
      _check(key);
      return result;
    } on SecondFactorFailure {
      rethrow;
    } on Object catch (error) {
      _check(key);
      throw switch (error) {
        IOException() ||
        TimeoutException() ||
        sb.AuthRetryableFetchException() => SecondFactorFailure.network,
        sb.AuthException(
          code: 'mfa_verification_failed' ||
              'mfa_challenge_expired' ||
              'mfa_challenge_mismatch' ||
              'mfa_factor_not_found',
        ) =>
          SecondFactorFailure.invalid,
        sb.AuthException(statusCode: '429') => SecondFactorFailure.limited,
        sb.AuthException(statusCode: '401' || '403') =>
          SecondFactorFailure.denied,
        _ => SecondFactorFailure.unavailable,
      };
    } finally {
      if (lock != null) {
        _owner._factorWrite = null;
        _owner._sessionChange = null;
        lock.complete();
      }
    }
  }

  Future<List<sb.Factor>> _factors(Object key) async {
    final user = (await _auth.getUser().timeout(_timeout)).user;
    _check(key);
    if (user == null || user.id != _current().user?.id) {
      throw SecondFactorFailure.denied;
    }
    final factors = user.factors ?? const <sb.Factor>[];
    return factors.where((f) => f.factorType == sb.FactorType.totp).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
  }

  @override
  Future<List<AuthenticatorDevice>> devices(Object sessionKey) => _run(
    sessionKey,
    () async => [
      for (final factor in await _factors(sessionKey))
        if (factor.status == sb.FactorStatus.verified)
          AuthenticatorDevice(id: factor.id, createdAt: factor.createdAt),
    ],
  );

  @override
  Future<AuthenticatorSetup> enroll(Object sessionKey) =>
      _run(sessionKey, () async {
        _check(sessionKey, manage: true);
        final factors = await _factors(sessionKey);
        final count = factors
            .where((f) => f.status == sb.FactorStatus.verified)
            .length;
        if (count >= 2) throw SecondFactorFailure.limited;
        // An abandoned pairing never replaces an active authenticator.
        for (final factor in factors.where(
          (f) => f.status == sb.FactorStatus.unverified,
        )) {
          _check(sessionKey, manage: true);
          await _auth.mfa.unenroll(factor.id).timeout(_timeout);
        }
        _check(sessionKey, manage: true);
        final enrollment = await _auth.mfa
            .enroll(
              issuer: 'CityMate',
              friendlyName: 'CityMate ${DateTime.now().microsecondsSinceEpoch}',
            )
            .timeout(_timeout);
        final data = enrollment.totp;
        if (data == null || data.secret.isEmpty) {
          throw SecondFactorFailure.unavailable;
        }
        const prefix = 'data:image/svg+xml;utf-8,';
        final svg = data.qrCode;
        return AuthenticatorSetup(
          id: enrollment.id,
          secret: data.secret,
          qrSvg: svg.startsWith(prefix) ? svg.substring(prefix.length) : svg,
        );
      }, write: true);

  @override
  Future<void> verify(
    Object sessionKey,
    String id,
    String code,
  ) => _run(sessionKey, () async {
    if (!RegExp(r'^[0-9]{6}$').hasMatch(code)) {
      throw SecondFactorFailure.invalid;
    }
    final login = _current().requiresSecondFactor;
    final factors = await _factors(sessionKey);
    if (!factors.any(
      (f) =>
          f.id == id &&
          f.status ==
              (login ? sb.FactorStatus.verified : sb.FactorStatus.unverified),
    )) {
      throw SecondFactorFailure.denied;
    }
    _check(sessionKey, manage: !login);
    final challenge = await _auth.mfa.challenge(factorId: id).timeout(_timeout);
    _check(sessionKey, manage: !login);
    // Keep the session lock until GoTrue has actually finished its write.
    final result = await _auth.mfa.verify(
      factorId: id,
      challengeId: challenge.id,
      code: code,
    );
    if (result.user.id != _current().user?.id ||
        _auth.mfa.getAuthenticatorAssuranceLevel().currentLevel !=
            sb.AuthenticatorAssuranceLevels.aal2) {
      throw SecondFactorFailure.denied;
    }
  }, write: true);

  @override
  Future<void> remove(
    Object sessionKey,
    String id, {
    required Set<String> confirmedDevices,
  }) => _run(sessionKey, () async {
    _check(sessionKey, manage: true);
    final factors = await _factors(sessionKey);
    final currentIds = factors
        .where((f) => f.status == sb.FactorStatus.verified)
        .map((f) => f.id)
        .toSet();
    // A different device may have removed the backup while the dialog
    // was open. Discard the decision if the set the user saw changed.
    if (!currentIds.contains(id) ||
        currentIds.length != confirmedDevices.length ||
        !currentIds.containsAll(confirmedDevices)) {
      throw SecondFactorFailure.changed;
    }
    if (_auth.mfa.getAuthenticatorAssuranceLevel().currentLevel !=
        sb.AuthenticatorAssuranceLevels.aal2) {
      throw SecondFactorFailure.denied;
    }
    _check(sessionKey, manage: true);
    await _auth.mfa.unenroll(id).timeout(_timeout);
    _check(sessionKey);
    await _auth.refreshSession();
    if ((await _factors(sessionKey)).any((f) => f.id == id)) {
      throw SecondFactorFailure.unavailable;
    }
  }, write: true);
}
