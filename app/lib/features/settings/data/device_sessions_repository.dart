import 'dart:async';
import 'dart:io';

import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final deviceSessionsRepositoryProvider = Provider<DeviceSessionsRepository>(
  (ref) => throw StateError('Missing device sessions repository'),
);

enum DeviceSessionFailure implements Exception {
  network,
  denied,
  unavailable,
  unconfirmed,
  busy,
}

class DeviceSession {
  const DeviceSession({
    required this.isCurrent,
    required this.startedAt,
    this.refreshedAt,
    this.platform,
  });

  factory DeviceSession.fromRow(Map<String, dynamic> row) {
    final platform = row['platform'];
    if (platform != null && platform != 'android' && platform != 'ios') {
      throw DeviceSessionFailure.unavailable;
    }
    final refreshed = row['refreshed_at'] as String?;
    return DeviceSession(
      isCurrent: row['is_current'] as bool,
      startedAt: DateTime.parse(row['started_at'] as String),
      refreshedAt: refreshed == null ? null : DateTime.parse(refreshed),
      platform: platform as String?,
    );
  }

  final bool isCurrent;
  final DateTime startedAt;
  final DateTime? refreshedAt;
  final String? platform;
}

class DevicePage {
  const DevicePage({required this.sessions, this.hasMore = false});
  final List<DeviceSession> sessions;
  final bool hasMore;
}

abstract interface class DeviceSessionsRepository {
  Future<DevicePage> read(Object sessionKey, {int offset = 0});
  Future<DevicePage> signOutOthers(Object sessionKey);
}

class SupabaseDeviceSessionsRepository implements DeviceSessionsRepository {
  SupabaseDeviceSessionsRepository(this._client, this._session);

  final sb.SupabaseClient _client;
  final AuthState Function() _session;
  static const _timeout = Duration(seconds: 12);
  static const _pageSize = 20;
  Object? _writing;

  // Never carry a confirmation across logins, even for the same account.
  void _check(Object key) {
    final state = _session();
    if (!identical(state.sessionKey, key) ||
        state.user == null ||
        state.needsRegistration ||
        state.requiresPasswordReset ||
        state.user!.id != _client.auth.currentUser?.id) {
      throw DeviceSessionFailure.denied;
    }
  }

  Future<DevicePage> _run(
    Object key,
    Future<DevicePage> Function() action,
  ) async {
    _check(key);
    try {
      final result = await action();
      _check(key);
      return result;
    } on DeviceSessionFailure {
      rethrow;
    } on Object catch (error) {
      _check(key);
      throw switch (error) {
        IOException() ||
        TimeoutException() ||
        sb.AuthRetryableFetchException() => DeviceSessionFailure.network,
        sb.PostgrestException(code: '42501' || 'PGRST301') ||
        sb.AuthException(
          statusCode: '401' || '403',
        ) => DeviceSessionFailure.denied,
        _ => DeviceSessionFailure.unavailable,
      };
    }
  }

  @override
  Future<DevicePage> read(Object sessionKey, {int offset = 0}) =>
      _run(sessionKey, () => _fetch(offset));

  Future<DevicePage> _fetch(int offset) async {
    final rows = await _client
        .rpc<sb.PostgrestList>(
          'list_own_sessions',
          params: {'p_offset': offset},
        )
        .timeout(_timeout);
    if (offset == 0 && rows.isEmpty) throw DeviceSessionFailure.denied;
    final sessions = <DeviceSession>[];
    for (final (i, row) in rows.indexed) {
      final device = DeviceSession.fromRow(row);
      if (device.isCurrent != (offset == 0 && i == 0)) {
        throw DeviceSessionFailure.denied;
      }
      if (i < _pageSize) sessions.add(device);
    }
    return DevicePage(sessions: sessions, hasMore: rows.length > _pageSize);
  }

  @override
  Future<DevicePage> signOutOthers(Object sessionKey) => _run(
    sessionKey,
    () async {
      if (identical(_writing, sessionKey)) throw DeviceSessionFailure.busy;
      _writing = sessionKey;
      try {
        final before = await _fetch(0);
        _check(sessionKey);
        if (before.sessions.length == 1) return before;
        await _client.auth
            .signOut(scope: sb.SignOutScope.others)
            .timeout(_timeout);
        _check(sessionKey);
        // GoTrue may ignore a rejected logout. Only a fresh read of the current
        // session, alone, confirms completion.
        final after = await _fetch(0);
        if (after.sessions.length != 1) throw DeviceSessionFailure.unconfirmed;
        return after;
      } finally {
        if (identical(_writing, sessionKey)) _writing = null;
      }
    },
  );
}
