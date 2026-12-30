import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => throw StateError('Missing notification repository'),
);

enum NoticeTopic { appointment, business, reply, pharmacy, price }

enum NoticeChannel { push, email, sms }

bool canManageNotices(AuthState session) =>
    session.isAuthenticated &&
    !session.needsRegistration &&
    !session.requiresSecondFactor &&
    !session.requiresPasswordReset;

/// Effective preferences. Device permission, transport availability and
/// marketing consent are separate from this account-level selection.
class NoticeSettings {
  NoticeSettings._(
    this.premium,
    this.canEmail,
    this.canSms,
    this._selected, {
    this.quietHours,
    this.saving = false,
    this.quietHoursUnconfirmed = false,
  });

  factory NoticeSettings.fromJson(Map<String, dynamic> data) {
    final topics = data['topics'] as Map<String, dynamic>;
    final selected = <(NoticeTopic, NoticeChannel)>{};
    for (final topic in NoticeTopic.values) {
      final row = topics[topic.name] as Map<String, dynamic>;
      for (final channel in NoticeChannel.values) {
        if (row[channel.name] as bool) selected.add((topic, channel));
      }
    }
    return NoticeSettings._(
      data['premium'] as bool,
      data['can_email'] as bool,
      data['can_sms'] as bool,
      selected,
      quietHours: data['quiet_hours'] == null
          ? null
          : QuietHours.fromJson(data['quiet_hours'] as Map<String, dynamic>),
    );
  }

  final bool premium;
  final bool canEmail;
  final bool canSms;
  // Older deployments can still serve the channel matrix without a schedule.
  final QuietHours? quietHours;
  final bool saving;
  // Local only. A server snapshot (including a channel update) clears this flag.
  final bool quietHoursUnconfirmed;
  final Set<(NoticeTopic, NoticeChannel)> _selected;

  bool available(NoticeTopic topic, NoticeChannel channel) =>
      (topic != NoticeTopic.price || premium) &&
      switch (channel) {
        NoticeChannel.push => true,
        NoticeChannel.email => canEmail,
        NoticeChannel.sms => canSms,
      };

  bool isOn(NoticeTopic topic, NoticeChannel channel) =>
      available(topic, channel) && _selected.contains((topic, channel));

  NoticeSettings withSaveState({
    required bool saving,
    bool? quietHoursUnconfirmed,
  }) => NoticeSettings._(
    premium,
    canEmail,
    canSms,
    _selected,
    quietHours: quietHours,
    saving: saving,
    quietHoursUnconfirmed: quietHoursUnconfirmed ?? this.quietHoursUnconfirmed,
  );

  Map<String, dynamic> toJson() => {
    'premium': premium,
    'can_email': canEmail,
    'can_sms': canSms,
    if (quietHours != null) 'quiet_hours': quietHours!.toJson(),
    'topics': {
      for (final t in NoticeTopic.values)
        t.name: {
          for (final c in NoticeChannel.values) c.name: isOn(t, c),
        },
    },
  };
}

abstract interface class NotificationRepository {
  Future<NoticeSettings> load(AuthState session);
  Future<NoticeSettings> saveQuietHours(AuthState session, QuietHours value);
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  });
}

class SupabaseNotificationRepository implements NotificationRepository {
  SupabaseNotificationRepository(this._client, this._current);
  final sb.SupabaseClient _client;
  final AuthState Function() _current;

  void _check(AuthState session) {
    final now = _current();
    if (!canManageNotices(now) ||
        !identical(session.sessionKey, now.sessionKey) ||
        session.user?.id != now.user?.id ||
        now.user?.id != _client.auth.currentUser?.id) {
      throw StateError('Inactive account');
    }
  }

  Future<NoticeSettings> _call(
    AuthState session,
    String name, [
    Map<String, dynamic>? params,
  ]) async {
    _check(session);
    final token = _client.auth.currentSession!.accessToken;
    final response = await _client
        .rpc<Map<String, dynamic>>(name, params: params)
        .setHeader('Authorization', 'Bearer $token')
        .timeout(const Duration(seconds: 12));
    _check(session);
    return NoticeSettings.fromJson(response);
  }

  @override
  Future<NoticeSettings> load(AuthState session) =>
      _call(session, 'get_notification_preferences');

  @override
  Future<NoticeSettings> saveQuietHours(AuthState session, QuietHours value) =>
      _call(session, 'set_quiet_hours', {
        'p_enabled': value.enabled,
        'p_start_minute': value.startMinute,
        'p_end_minute': value.endMinute,
        'p_time_zone': value.timeZone,
      });

  @override
  Future<NoticeSettings> set(
    AuthState session,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) => _call(session, 'set_notification_preference', {
    'p_topic': topic.name,
    'p_channel': channel.name,
    'p_enabled': enabled,
  });
}
