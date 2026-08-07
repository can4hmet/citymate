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
