/// Why a six-digit code was sent.
///
/// The code screen looks identical either way — six boxes, a countdown, a
/// resend — but what the digits *do* differs: one activates a new account,
/// the other opens a short window in which a password can be changed. They
/// are verified against different endpoints and they lead to different
/// screens, so the screen has to be told which one it is holding.
///
/// Carried in the route rather than inferred, because a deep link that
/// arrives with the wrong assumption would silently verify against the
/// wrong endpoint and report a perfectly good code as invalid.
enum VerificationPurpose {
  /// A new account, waiting to be activated.
  signUp,

  /// A forgotten password. Verifying gives a session just long enough to
  /// set a new one.
  passwordReset
  ;

  String get wireValue => switch (this) {
    VerificationPurpose.signUp => 'kayit',
    VerificationPurpose.passwordReset => 'sifre',
  };

  /// Falls back to sign-up, which is the only purpose that existed before
  /// this enum did — an old link keeps working.
  static VerificationPurpose fromWire(String? value) => switch (value) {
    'sifre' => VerificationPurpose.passwordReset,
    _ => VerificationPurpose.signUp,
  };
}
