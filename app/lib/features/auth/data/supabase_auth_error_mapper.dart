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

  // Codes are checked before messages: messages are localised by the
  // GoTrue instance and have changed between releases, codes have not.
  return switch (code) {
    'email_not_confirmed' => const AuthFailure.emailNotConfirmed(),
    'weak_password' => const AuthFailure.weakPassword(),
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' ||
    'over_sms_send_rate_limit' => const AuthFailure.rateLimited(),
    'invalid_credentials' ||
    // A user who signed up with Google has no password to check. Telling
    // them so would confirm the address exists, so it is folded in here.
    'user_not_found' => const AuthFailure.invalidCredentials(),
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
  if (message.contains('failed host lookup') ||
      message.contains('connection') ||
      message.contains('network')) {
    return const AuthFailure.network();
  }
  return AuthFailure.unexpected(error.code ?? 'auth_${error.statusCode}');
}
