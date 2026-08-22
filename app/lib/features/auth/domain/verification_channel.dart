/// How a six-digit code reached the person waiting to type it.
///
/// One enum rather than two nearly identical screens: the code entry, the
/// resend cooldown, the lockout and the "wrong code" handling are the same
/// in both cases, and the only real differences are which repository call
/// verifies it and the two sentences around it.
enum VerificationChannel {
  email,
  phone
  ;

  /// The value carried in the route, so a deep link is readable and does
  /// not depend on the enum's declaration order.
  String get wireValue => switch (this) {
    VerificationChannel.email => 'eposta',
    VerificationChannel.phone => 'telefon',
  };

  /// Falls back to email for anything unrecognised: a mangled link should
  /// land on a working screen, not a crash.
  static VerificationChannel fromWire(String? value) => switch (value) {
    'telefon' => VerificationChannel.phone,
    _ => VerificationChannel.email,
  };
}
