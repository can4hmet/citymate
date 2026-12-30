import 'package:flutter/foundation.dart';

enum PremiumStatus { free, scheduled, active, expired, revoked }

/// A read-only account snapshot. Only the server can grant access.
@immutable
class PremiumAccess {
  const PremiumAccess._(
    this.status,
    this.checkedAt,
    this.startsAt,
    this.expiresAt,
    this.revokedAt,
  );

  factory PremiumAccess.fromJson(Map<String, dynamic> json) {
    const invalid = FormatException('Inconsistent Premium status');
    DateTime? read(String field) {
      final raw = json[field];
      if (raw == null && json.containsKey(field)) return null;
      if (raw is! String || !(raw.endsWith('Z') || raw.endsWith('+00:00'))) {
        throw invalid;
      }
      final date = DateTime.tryParse(raw);
      // Reject calendar rollovers that DateTime.parse normally accepts.
      if (date == null ||
          !date.isUtc ||
          !raw.startsWith(date.toIso8601String().substring(0, 19))) {
        throw invalid;
      }
      return date;
    }

    final checked = read('checked_at');
    if (checked == null) throw invalid;
    final start = read('starts_at');
    final end = read('expires_at');
    final revoked = read('revoked_at');
    final PremiumStatus status;
    if (start == null && end == null && revoked == null) {
      status = PremiumStatus.free;
    } else {
      if (start == null || end == null || !end.isAfter(start)) throw invalid;
      status = revoked != null
          ? PremiumStatus.revoked
          : checked.isBefore(start)
          ? PremiumStatus.scheduled
          : checked.isBefore(end)
          ? PremiumStatus.active
          : PremiumStatus.expired;
    }
    if (status.name != json['status']) throw invalid;
    return PremiumAccess._(status, checked, start, end, revoked);
  }

  final PremiumStatus status;
  final DateTime checkedAt;
  final DateTime? startsAt;
  final DateTime? expiresAt;
  final DateTime? revokedAt;

  DateTime? get nextChange => switch (status) {
    PremiumStatus.scheduled => startsAt,
    PremiumStatus.active => expiresAt,
    _ => null,
  };

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'checked_at': checkedAt.toIso8601String(),
    'starts_at': startsAt?.toIso8601String(),
    'expires_at': expiresAt?.toIso8601String(),
    'revoked_at': revokedAt?.toIso8601String(),
  };
}
