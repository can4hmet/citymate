enum SecondFactorFailure implements Exception {
  network,
  invalid,
  limited,
  denied,
  unavailable,
  busy,
  changed,
}

class AuthenticatorDevice {
  const AuthenticatorDevice({required this.id, required this.createdAt});
  final String id;
  final DateTime createdAt;
}

/// A transient response for the pairing screen only. Never serialize or log it.
class AuthenticatorSetup {
  const AuthenticatorSetup({
    required this.id,
    required this.qrSvg,
    required this.secret,
  });
  final String id;
  final String qrSvg;
  final String secret;
}

abstract interface class SecondFactorRepository {
  Future<List<AuthenticatorDevice>> devices(Object sessionKey);
  Future<AuthenticatorSetup> enroll(Object sessionKey);
  Future<void> verify(Object sessionKey, String id, String code);
  Future<void> remove(
    Object sessionKey,
    String id, {
    required Set<String> confirmedDevices,
  });
}
