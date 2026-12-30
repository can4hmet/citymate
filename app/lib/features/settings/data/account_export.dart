import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/profile_avatar.dart';
import 'package:citymate/features/legal/data/legal_documents.dart';
import 'package:citymate/features/premium/domain/premium_access.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final accountExporterProvider = Provider<AccountExporter>(
  (ref) => throw StateError('Missing account exporter'),
);

enum ExportResult { saved, cancelled, changed, failed, busy }

bool mayExport(AuthState state) =>
    state.isAuthenticated &&
    !state.requiresSecondFactor &&
    !state.requiresPasswordReset &&
    !state.needsRegistration;

typedef _Json = Map<String, dynamic>;

abstract interface class ExportApi {
  Future<Map<String, dynamic>> page(AuthState session, int offset);
  Future<bool> verify(AuthState session);
}

class SupabaseExportApi implements ExportApi {
  SupabaseExportApi(this._client);
  final sb.SupabaseClient _client;

  Future<T> _read<T>(AuthState session, String rpc, _Json params) {
    final login = _client.auth.currentSession;
    if (login == null || login.user.id != session.user?.id) {
      throw StateError('Inactive account');
    }
    return _client
        .rpc<T>(rpc, params: params)
        .setHeader('Authorization', 'Bearer ${login.accessToken}')
        .timeout(const Duration(seconds: 15));
  }

  @override
  Future<Map<String, dynamic>> page(AuthState session, int offset) async {
    final page = await _read<_Json>(session, 'export_own_data', {
      'p_offset': offset,
    });
    // The Premium migration reads both values in one server snapshot.
    // Earlier servers still need a separate notification request.
    if (offset == 0 && !page.containsKey('notification_preferences')) {
      page['notification_preferences'] = await _read<_Json>(
        session,
        'get_notification_preferences',
        const {},
      );
    }
    return page;
  }

  @override
  Future<bool> verify(AuthState session) async =>
      await _read<String>(session, 'registration_consent_status', {
        'p_version': LegalDocuments.currentVersion,
      }) ==
      'accepted';
}

/// Keep personal data out of widget state, caches and logs. The platform
/// retains only a destination until the final session check.
class AccountExporter {
  AccountExporter(this._api, this._current, {required bool Function() unlocked})
    : _unlocked = unlocked;

  final ExportApi _api;
  final AuthState Function() _current;
  final bool Function() _unlocked;
  static const _channel = MethodChannel('citymate/account_export');
  static int _sequence = 0;
  bool _busy = false;

  Future<ExportResult> save(AuthState session, bool Function() active) async {
    bool current() {
      if (!active()) return false;
      final state = _current();
      return mayExport(state) &&
          identical(session.sessionKey, state.sessionKey) &&
          state.user?.id == session.user?.id;
    }

    if (_busy) return ExportResult.busy;
    if (!mayExport(session) || !current() || !_unlocked()) {
      return ExportResult.changed;
    }
    _busy = true;
    var chosen = false;
    try {
      final document = _Document();
      var offset = 0;
      do {
        final page = await _api.page(session, offset);
        if (!current() ||
            !_unlocked() ||
            page['owner_id'] != session.user!.id) {
          return ExportResult.changed;
        }
        document.append(page, offset);
        offset += 20;
      } while (!document.complete);
      final bytes = await document.encode();
      if (!current() || !_unlocked()) return ExportResult.changed;
      chosen = await _channel.invokeMethod<bool>('choose') ?? false;
      if (!chosen) return ExportResult.cancelled;

      // A system picker can background the activity and trigger app lock.
      // Never write behind the lock screen, even for the same account.
      final wait = Stopwatch()..start();
      while (current() &&
          !_unlocked() &&
          wait.elapsed < const Duration(minutes: 2)) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
      if (!current() || !_unlocked()) return ExportResult.changed;

      // A cloud drive may take time to open its stream. Only release the
      // bytes once, when the destination is ready, after rechecking the
      // server session and the currently visible screen.
      final request = ++_sequence;
      var pending = true;
      var released = false;
      var failure = ExportResult.failed;
      _channel.setMethodCallHandler((call) async {
        if (call.method != 'payload' || call.arguments != request || !pending) {
          return null;
        }
        pending = false;
        try {
          if (!current() ||
              !_unlocked() ||
              !await _api.verify(session) ||
              !current() ||
              !_unlocked()) {
            failure = ExportResult.changed;
            return null;
          }
        } on Object {
          return null;
        }
        released = true;
        return bytes;
      });
      try {
        final saved = await _channel.invokeMethod<bool>('write', request);
        if (!released || saved != true) return failure;
      } finally {
        _channel.setMethodCallHandler(null);
      }
      chosen = false;
      return current() ? ExportResult.saved : ExportResult.changed;
    } on Object {
      return current() ? ExportResult.failed : ExportResult.changed;
    } finally {
      if (chosen) {
        try {
          await _channel.invokeMethod<void>('discard');
        } on Object {
          // Cleanup is best effort if the activity has gone away.
        }
      }
      _busy = false;
    }
  }
}

// Project each row again. A new server field must never silently turn
// into something written to a user's shared document.
class _Document {
  static const _fields = {
    'consents': [
      'consent_type',
      'granted',
      'document_version',
      'recorded_at',
      'explicit_acceptance',
    ],
    'sessions': ['is_current', 'started_at', 'refreshed_at', 'platform'],
    'reviews': [
      'review_id',
      'place_id',
      'author_label',
      'body',
      'published_at',
    ],
    'blocks': ['kind', 'created_at'],
    'reports': ['receipt', 'topic', 'description', 'created_at', 'status'],
  };
  final _rows = <String, List<_Json>>{};
  late final _Json _profile;
  late final NoticeSettings _notifications;
  PremiumAccess? _premium;
  late final _Json _totals;
  ProfileAvatar? _photo;

  bool get complete =>
      _rows.keys.every((key) => _rows[key]!.length == _totals[key]);

  static _Json _select(_Json source, List<String> keys) {
    final out = <String, dynamic>{};
    for (final key in keys) {
      final value = source[key];
      if (!source.containsKey(key) ||
          !(value == null || value is String || value is bool)) {
        throw const FormatException('Unexpected account data');
      }
      out[key] = value;
    }
    return out;
  }

  void append(_Json page, int offset) {
    final totals = page['totals'] as _Json;
    if (offset == 0) {
      _totals = totals;
      // Older deployments only include the notification eligibility flag.
      if (page.containsKey('premium_status')) {
        _premium = PremiumAccess.fromJson(page['premium_status'] as _Json);
      }
      _notifications = NoticeSettings.fromJson(
        page['notification_preferences'] as _Json,
      );
      final premium = _premium;
      if (premium != null &&
          _notifications.premium != (premium.status == PremiumStatus.active)) {
        throw const FormatException('Inconsistent account status');
      }
      final profile = page['profile'] as _Json;
      _profile = _select(
        profile,
        const [
          'display_name',
          'account_type',
          'created_at',
          'updated_at',
          'email',
          'email_confirmed_at',
          'phone',
          'phone_confirmed_at',
          'mfa_enabled',
          'map_location_enabled',
        ],
      )..['providers'] = (profile['providers'] as List).cast<String>().toList();
      final rgb = profile['avatar_rgb'] as String?;
      if (rgb != null) _photo = ProfileAvatar(rgb);
    }
    for (final entry in _fields.entries) {
      final key = entry.key;
      // Older servers omit the collection and its count together.
      // Switching export formats half way through invalidates the file.
      if (key == 'reports' &&
          !_totals.containsKey(key) &&
          !totals.containsKey(key) &&
          !page.containsKey(key)) {
        continue;
      }
      final total = totals[key] as int;
      final items = page[key] as List;
      if (total < 0 ||
          total != _totals[key] ||
          items.length != (total - offset).clamp(0, 20)) {
        throw const FormatException('Account data changed');
      }
      (_rows[key] ??= []).addAll(
        items.map((item) => _select(item as _Json, entry.value)),
      );
    }
  }

  Future<Uint8List> encode() async {
    final photo = _photo;
    _profile['avatar_png_base64'] = photo == null ? null : await _png(photo);
    const encoder = JsonEncoder.withIndent('  ');
    return utf8.encode(
      encoder.convert({
        'format_version': 1,
        'exported_at': DateTime.now().toUtc().toIso8601String(),
        'profile': _profile,
        'notification_preferences': _notifications.toJson(),
        if (_premium case final premium?) 'premium_status': premium.toJson(),
        ..._rows,
      }),
    );
  }

  Future<String> _png(ProfileAvatar photo) async {
    final ready = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      photo.rgba,
      ProfileAvatar.side,
      ProfileAvatar.side,
      ui.PixelFormat.rgba8888,
      ready.complete,
    );
    final image = await ready.future;
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw const FormatException('Invalid thumbnail');
      return base64Encode(Uint8List.sublistView(bytes));
    } finally {
      image.dispose();
    }
  }
}
