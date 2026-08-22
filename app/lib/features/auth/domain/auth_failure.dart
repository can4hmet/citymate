/// Everything that can go wrong on the way in, as a closed set.
///
/// A sealed type rather than raw exceptions so a caller cannot forget a
/// case: adding a member breaks every `switch` that handles failures,
/// which is precisely when we want to be interrupted.
///
/// **`invalidCredentials` deliberately does not say what was wrong.**
/// CLAUDE.md §1.11 requires a clear but safe message "hangi alanın yanlış
/// olduğunu ele vermeden" — telling someone the password was wrong also
/// tells them the address is registered, which turns the sign-in form into
/// a tool for discovering who has an account. One failure covers both a
/// wrong address and a wrong password, and it must stay that way.
sealed class AuthFailure implements Exception {
  const AuthFailure();

  /// Wrong address, wrong password, or no such account — indistinguishable
  /// on purpose.
  const factory AuthFailure.invalidCredentials() = InvalidCredentialsFailure;

  /// The address is registered but has not been confirmed yet.
  const factory AuthFailure.emailNotConfirmed() = EmailNotConfirmedFailure;

  const factory AuthFailure.weakPassword() = WeakPasswordFailure;

  /// Sign-up refused because the address already has an account.
  ///
  /// **The server says this out loud, so the client cannot hide it.** With
  /// email confirmation switched off, GoTrue answers a repeat sign-up with
  /// `422 user_already_exists` rather than silently re-sending, so there is
  /// no version of this app that keeps the fact secret. Given that, showing
  /// a support code instead of the plain reason costs the user a working
  /// path — signing in — and buys nothing.
  const factory AuthFailure.emailAlreadyRegistered() =
      EmailAlreadyRegisteredFailure;

  /// The server would not accept the address as an address.
  ///
  /// The client validator is deliberately permissive (see
  /// `validateEmail`), so the two disagree at the edges. When they do, the
  /// user needs the ordinary sentence about a typo, not a code to quote at
  /// support.
  const factory AuthFailure.invalidEmail() = InvalidEmailFailure;

  /// The six-digit code was wrong, already used, or has expired.
  ///
  /// One case for all three, and here — unlike
  /// [InvalidCredentialsFailure] — that is for the user's sake rather than
  /// for safety: someone staring at a
  /// code they just typed cannot act differently on "wrong" than on
  /// "expired", and the answer to both is the same button.
  const factory AuthFailure.invalidCode() = InvalidCodeFailure;

  /// A sign-in method the server has not been configured for.
  ///
  /// Its own case because it is the one failure that is **our** fault and
  /// not the user's, and the only honest thing to say about it is that the
  /// method is not available yet — never "try again".
  const factory AuthFailure.providerUnavailable(String provider) =
      ProviderUnavailableFailure;

  /// Too many attempts. [retryAfter] is null when the server does not say.
  const factory AuthFailure.rateLimited({Duration? retryAfter}) =
      RateLimitedFailure;

  /// No usable connection. Distinct from every other case because it is
  /// the only one where "try again" is honest advice.
  const factory AuthFailure.network() = NetworkFailure;

  const factory AuthFailure.unexpected(String detail) = UnexpectedFailure;
}

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();
}

final class EmailNotConfirmedFailure extends AuthFailure {
  const EmailNotConfirmedFailure();
}

final class WeakPasswordFailure extends AuthFailure {
  const WeakPasswordFailure();
}

final class EmailAlreadyRegisteredFailure extends AuthFailure {
  const EmailAlreadyRegisteredFailure();
}

final class InvalidEmailFailure extends AuthFailure {
  const InvalidEmailFailure();
}

final class InvalidCodeFailure extends AuthFailure {
  const InvalidCodeFailure();
}

final class ProviderUnavailableFailure extends AuthFailure {
  const ProviderUnavailableFailure(this.provider);

  /// Shown to the user, so it is the method's name as a person calls it —
  /// "Google", "Apple", "SMS" — not an internal identifier.
  final String provider;
}

final class RateLimitedFailure extends AuthFailure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;
}

final class NetworkFailure extends AuthFailure {
  const NetworkFailure();
}

final class UnexpectedFailure extends AuthFailure {
  const UnexpectedFailure(this.detail);

  /// For logs and bug reports. Never rendered to a user, and never
  /// carrying anything personal — §1.7 forbids personal data in logs.
  final String detail;
}
