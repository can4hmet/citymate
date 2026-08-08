import 'dart:async';
import 'dart:io';

import 'package:citymate/features/auth/data/supabase_auth_error_mapper.dart';
import 'package:citymate/features/auth/domain/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// The mapper is the seam between a service we do not control and a UI
/// that must never leak. These tests exist less to check plumbing than to
/// pin two promises: nothing unrecognised is ever described to the user,
/// and no failure distinguishes a registered address from an unknown one.
void main() {
  group('recognised auth codes', () {
    test('email_not_confirmed reaches the "check your inbox" step', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Email not confirmed',
          code: 'email_not_confirmed',
        ),
      );
      expect(failure, isA<EmailNotConfirmedFailure>());
    });

    test('weak_password is recognised by code and by message', () {
      expect(
        mapAuthError(const sb.AuthException('x', code: 'weak_password')),
        isA<WeakPasswordFailure>(),
      );
      expect(
        mapAuthError(
          const sb.AuthException('Password should be at least 8 characters'),
        ),
        isA<WeakPasswordFailure>(),
        reason: 'older GoTrue releases send no code for this',
      );
    });

    test('every rate-limit variant maps to one failure', () {
      for (final code in [
        'over_request_rate_limit',
        'over_email_send_rate_limit',
        'over_sms_send_rate_limit',
      ]) {
        expect(
          mapAuthError(sb.AuthException('x', code: code)),
          isA<RateLimitedFailure>(),
          reason: '$code should be a rate limit',
        );
      }
      expect(
        mapAuthError(const sb.AuthException('x', statusCode: '429')),
        isA<RateLimitedFailure>(),
      );
    });
  });

  group('account enumeration', () {
    test('a missing user is indistinguishable from a wrong password', () {
      final unknownAddress = mapAuthError(
        const sb.AuthException('User not found', code: 'user_not_found'),
      );
      final wrongPassword = mapAuthError(
        const sb.AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
      );

      expect(unknownAddress, isA<InvalidCredentialsFailure>());
      expect(
        unknownAddress.runtimeType,
        wrongPassword.runtimeType,
        reason: 'a difference here is an account-enumeration oracle',
      );
    });

    test('an unrecognised server message is never carried to the UI', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'duplicate key value violates unique constraint "profiles_pkey"',
          code: 'unexpected_failure',
        ),
      );

      expect(failure, isA<UnexpectedFailure>());
      expect(
        (failure as UnexpectedFailure).detail,
        isNot(contains('profiles_pkey')),
        reason: 'schema detail must not survive the data layer',
      );
    });
  });

  group('connectivity', () {
    test('offline errors are network failures, not mystery errors', () {
      final offline = <Object>[
        const SocketException('Failed host lookup'),
        const HttpException('connection closed'),
        TimeoutException('too slow'),
        sb.AuthRetryableFetchException(),
      ];

      for (final error in offline) {
        expect(
          mapAuthError(error),
          isA<NetworkFailure>(),
          reason: '${error.runtimeType} should read as offline',
        );
      }
    });
  });

  test('an AuthFailure passes through unchanged', () {
    const original = AuthFailure.weakPassword();
    expect(identical(mapAuthError(original), original), isTrue);
  });
}
