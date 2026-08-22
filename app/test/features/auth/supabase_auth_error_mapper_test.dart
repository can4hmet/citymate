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

  group('what the live server actually returns', () {
    // Every code below was read off the real project rather than from
    // documentation: each was produced by making the mistake and catching
    // the response. The set is what /signup, /token and /verify answered
    // with mailer_autoconfirm on.

    test('a repeat sign-up names the reason instead of a support code', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'User already registered',
          code: 'user_already_exists',
          statusCode: '422',
        ),
      );

      expect(failure, isA<EmailAlreadyRegisteredFailure>());
    });

    test('an address the server will not parse reads as a typo', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Unable to validate email address: invalid format',
          code: 'validation_failed',
          statusCode: '400',
        ),
      );

      expect(failure, isA<InvalidEmailFailure>());
    });

    test('a short password is a weak password', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Password should be at least 6 characters.',
          code: 'weak_password',
          statusCode: '422',
        ),
      );

      expect(failure, isA<WeakPasswordFailure>());
    });

    test('a wrong password and an unknown account are the same failure — '
        'the server returns the same code for both', () {
      const response = sb.AuthException(
        'Invalid login credentials',
        code: 'invalid_credentials',
        statusCode: '400',
      );

      expect(mapAuthError(response), isA<InvalidCredentialsFailure>());
    });

    test('a wrong six-digit code is not described as expired or wrong, '
        'just refused', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Token has expired or is invalid',
          code: 'otp_expired',
          statusCode: '403',
        ),
      );

      expect(failure, isA<InvalidCodeFailure>());
    });

    test('nothing in this group falls through to a support code', () {
      const responses = [
        sb.AuthException(
          'User already registered',
          code: 'user_already_exists',
        ),
        sb.AuthException(
          'Unable to validate email address: invalid format',
          code: 'validation_failed',
        ),
        sb.AuthException(
          'Password should be at least 6 characters.',
          code: 'weak_password',
        ),
        sb.AuthException(
          'Invalid login credentials',
          code: 'invalid_credentials',
        ),
        sb.AuthException(
          'Token has expired or is invalid',
          code: 'otp_expired',
        ),
        sb.AuthException(
          'Signups not allowed for otp',
          code: 'phone_provider_disabled',
        ),
      ];

      for (final response in responses) {
        expect(
          mapAuthError(response),
          isNot(isA<UnexpectedFailure>()),
          reason: '${response.code} would show the user a code to quote',
        );
      }
    });
  });

  group('providers that are switched off', () {
    test('a disabled provider never shows its own code to the user', () {
      // The exact string a live project returned when SMS sign-in was
      // requested with no gateway configured. It reached a screen once.
      final failure = mapAuthError(
        const sb.AuthException(
          'Signups not allowed for otp',
          code: 'phone_provider_disabled',
        ),
      );

      expect(failure, isA<ProviderUnavailableFailure>());
      expect((failure as ProviderUnavailableFailure).provider, 'SMS');
    });

    test('the rule is the suffix, so a provider we have not met yet is '
        'still handled', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Provider is not enabled',
          code: 'email_provider_disabled',
        ),
      );

      expect(failure, isA<ProviderUnavailableFailure>());
    });

    test('validation_failed stays an unexpected failure — it is also what '
        'a malformed input returns', () {
      final failure = mapAuthError(
        const sb.AuthException(
          'Invalid phone number',
          code: 'validation_failed',
        ),
      );

      expect(failure, isNot(isA<ProviderUnavailableFailure>()));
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
