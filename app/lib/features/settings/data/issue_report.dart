import 'dart:async';
import 'dart:io';

import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;
import 'package:uuid/uuid.dart';

final issueReporterProvider = Provider<IssueReporter>(
  (ref) => throw StateError('Missing issue reporter'),
);

enum IssueTopic {
  map('Harita ve konum'),
  account('Hesap ve giriş'),
  notifications('Bildirimler'),
  payment('Abonelik ve ödeme'),
  other('Diğer')
  ;

  const IssueTopic(this.label);
  final String label;
}

enum ReportFailure implements Exception {
  invalid,
  offline,
  limited,
  session,
  conflict,
  unavailable,
}

/// One immutable attempt, also used to retry after a lost response.
/// Neither the text nor the request key is written to device storage.
class IssueReport {
  IssueReport({required this.topic, required String description})
    : description = normalize(description),
      requestId = const Uuid().v4();

  final IssueTopic topic;
  final String description;
  final String requestId;

  static const minLength = 10;
  static const maxLength = 2000;

  // Same character boundaries as PostgreSQL char_length, including emoji.
  static const _blank =
      r'[\s\u0085\u00ad\u061c\u180e\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]';
  static final _edges = RegExp('^$_blank+|$_blank+\$');
  static final _controls = RegExp(r'[\x00-\x08\x0B-\x1F\x7F-\x9F]');

  static String normalize(String value) => value
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n')
      .replaceAll(_edges, '');

  static String? validate(String? value) {
    final text = normalize(value ?? '');
    if (text.isEmpty) return 'Karşılaştığın sorunu yaz.';
    if (_controls.hasMatch(text)) return 'Geçersiz karakterleri kaldır.';
    final length = text.runes.length;
    if (length < minLength) return 'En az $minLength karakter yaz.';
    if (length > maxLength) return 'En fazla $maxLength karakter yazabilirsin.';
    return null;
  }
}

class IssueReporter {
  IssueReporter.supabase(this._client, this._read);
  final sb.SupabaseClient _client;
  final AuthState Function() _read;

  static final _receipt = RegExp(r'^CM-[0-9A-F]{12}$');

  bool _current(AuthState session) {
    final active = _read();
    return active.isResolved &&
        !active.needsRegistration &&
        !active.requiresSecondFactor &&
        !active.requiresPasswordReset &&
        identical(active.sessionKey, session.sessionKey) &&
        active.user?.id == session.user?.id &&
        active.user?.id == _client.auth.currentSession?.user.id;
  }

  Future<String> submit(AuthState session, IssueReport report) async {
    if (!_current(session)) throw ReportFailure.session;
    if (IssueReport.validate(report.description) != null) {
      throw ReportFailure.invalid;
    }
    try {
      // Let the SDK refresh credentials. The server compares the actual
      // caller with the expected account (including null for a guest).
      final data = await _client
          .rpc<Map<String, dynamic>>(
            'submit_issue_report',
            params: {
              'p_request_id': report.requestId,
              'p_topic': report.topic.name,
              'p_description': report.description,
              'p_expected_user_id': session.user?.id,
            },
          )
          .timeout(const Duration(seconds: 15));
      if (!_current(session)) throw ReportFailure.session;
      final receipt = data['receipt'];
      if (receipt is! String || !_receipt.hasMatch(receipt)) {
        throw ReportFailure.unavailable;
      }
      return receipt;
    } on ReportFailure {
      rethrow;
    } on sb.PostgrestException catch (e) {
      throw switch (e.code) {
        'PT429' || '429' => ReportFailure.limited,
        '42501' || 'PGRST301' || 'PGRST303' || '401' => ReportFailure.session,
        '23505' => ReportFailure.conflict,
        '22023' => ReportFailure.invalid,
        _ => ReportFailure.unavailable,
      };
    } on sb.AuthRetryableFetchException {
      throw ReportFailure.offline;
    } on sb.AuthException {
      throw ReportFailure.session;
    } on TimeoutException {
      throw ReportFailure.offline;
    } on SocketException {
      throw ReportFailure.offline;
    } on Object {
      // Never surface server diagnostics or the submitted text in errors.
      throw ReportFailure.unavailable;
    }
  }
}
