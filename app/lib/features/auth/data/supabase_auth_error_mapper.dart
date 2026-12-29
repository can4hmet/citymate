import 'dart:async';
import 'dart:io';

import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Translates whatever the network layer throws into an [AuthFailure].
///
/// This lives on its own, as a pure function, because it is the riskiest
/// part of the data layer and the part hardest to reach through a real
/// client: getting it wrong means either a raw server message reaching a
/// user, or — worse — a distinguishable error that tells an attacker an
/// address is registered. As a free function it can be tested directly
/// against every code Supabase is known to emit.
///
/// The rule it enforces: **an unrecognised failure is never described.**
/// It becomes [UnexpectedFailure] carrying a short code for the logs, and
/// the UI shows its own generic sentence. Nothing the server said is ever
/// shown verbatim.
AuthFailure mapAuthError(Object error) {
  return switch (error) {
    AuthFailure() => error,
    // Must be tested before AuthException: it is a *subclass* of it, so
    // the general branch would swallow it and every offline sign-in would
    // read as an unknown server error instead of "no connection".
    sb.AuthRetryableFetchException() => const AuthFailure.network(),
    final sb.AuthException e => _fromAuthException(e),
    // Postgrest can surface during sign-up if the profile trigger fails.
    // The account still exists, so this is not a credential problem.
    final sb.PostgrestException e => AuthFailure.unexpected(
      e.code ?? 'postgrest',
    ),
    SocketException() ||
    HttpException() ||
    TimeoutException() ||
    // supabase_flutter wraps DNS and connectivity errors in this.
    sb.AuthRetryableFetchException() => const AuthFailure.network(),
    _ => AuthFailure.unexpected(error.runtimeType.toString()),
  };
}

AuthFailure _fromAuthException(sb.AuthException error) {
  final code = error.code?.toLowerCase();
  final message = error.message.toLowerCase();

  // **Checked as a suffix, not as a list of exact codes.** GoTrue names
  // these per provider — `phone_provider_disabled`,
  // `email_provider_disabled`, `oauth_provider_not_supported` — and the
  // first version of this listed the two it had seen. A project with SMS
  // switched off then showed a user the raw string
  // "phone_provider_disabled", which is exactly what §1.7 says must never
  // reach a screen. Anything ending in provider_disabled means the same
  // thing: ours to turn on, not theirs to retry.
  if (code != null && code.endsWith('provider_disabled')) {
    return AuthFailure.providerUnavailable(switch (code) {
      'phone_provider_disabled' => 'SMS',
      'email_provider_disabled' => 'E-posta',
      'anonymous_provider_disabled' => 'Misafir girişi',
      _ => 'Bu yöntem',
    });
  }

  // Codes are checked before messages: messages are localised by the
  // GoTrue instance and have changed between releases, codes have not.
  return switch (code) {
    'email_not_confirmed' => const AuthFailure.emailNotConfirmed(),
    // Only reachable when the project confirms nothing: with confirmation
    // on, GoTrue re-sends instead of admitting the address is taken.
    'user_already_exists' ||
    'email_exists' => const AuthFailure.emailAlreadyRegistered(),
    'weak_password' => const AuthFailure.weakPassword(),
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' ||
    'over_sms_send_rate_limit' => const AuthFailure.rateLimited(),
    'current_password_invalid' ||
    'current_password_required' ||
    'invalid_credentials' ||
    // A user who signed up with Google has no password to check. Telling
    // them so would confirm the address exists, so it is folded in here.
    'user_not_found' => const AuthFailure.invalidCredentials(),
    // The six-digit code paths. GoTrue uses one code for wrong, used and
    // expired, and so does the app: none of the three changes what the
    // person in front of the screen should do next.
    'otp_expired' || 'otp_disabled' => const AuthFailure.invalidCode(),
    // An OAuth provider the project does not offer. `validation_failed`
    // is deliberately *not* here: GoTrue also uses it for malformed
    // input, and calling that "unavailable" would blame the server for a
    // user's typo.
    'oauth_provider_not_supported' => const AuthFailure.providerUnavailable(
      'Bu yöntem',
    ),
    _ => _fromMessage(error, message),
  };
}

AuthFailure _fromMessage(sb.AuthException error, String message) {
  if (message.contains('email not confirmed')) {
    return const AuthFailure.emailNotConfirmed();
  }
  if (message.contains('password should be') ||
      message.contains('password is too short')) {
    return const AuthFailure.weakPassword();
  }
  if (error.statusCode == '429' || message.contains('rate limit')) {
    return const AuthFailure.rateLimited();
  }
  if (message.contains('invalid login credentials')) {
    return const AuthFailure.invalidCredentials();
  }
  if (message.contains('already registered') ||
      message.contains('already been registered')) {
    return const AuthFailure.emailAlreadyRegistered();
  }
  // `validation_failed` covers several things; only the email one has a
  // sentence a user can act on, so the rest still fall through to the
  // generic case rather than being guessed at.
  if (message.contains('unable to validate email address') ||
      message.contains('invalid email')) {
    return const AuthFailure.invalidEmail();
  }
  if (message.contains('token has expired') ||
      message.contains('invalid token') ||
      message.contains('otp')) {
    return const AuthFailure.invalidCode();
  }
  if (message.contains('provider is not enabled') ||
      message.contains('unsupported provider') ||
      message.contains('sms provider')) {
    return const AuthFailure.providerUnavailable('Bu yöntem');
  }
  if (message.contains('failed host lookup') ||
      message.contains('connection') ||
      message.contains('network')) {
    return const AuthFailure.network();
  }
  return AuthFailure.unexpected(error.code ?? 'auth_${error.statusCode}');
}
