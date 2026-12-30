import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/settings/data/notification_repository.dart';
import 'package:citymate/features/settings/data/quiet_hours.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final AsyncNotifierProvider<NotificationController, NoticeSettings>
notificationControllerProvider =
    AsyncNotifierProvider.autoDispose<NotificationController, NoticeSettings>(
      NotificationController.new,
      retry: (_, _) => null,
    );

enum NoticeChange { saved, changed, denied, busy, failed }

class NotificationController extends AsyncNotifier<NoticeSettings> {
  int _revision = 0;

  @override
  Future<NoticeSettings> build() {
    _revision++;
    final session = ref.watch(authControllerProvider);
    if (!canManageNotices(session)) throw StateError('Active account required');
    return ref.watch(notificationRepositoryProvider).load(session);
  }

  Future<NoticeChange> change(
    Object sessionKey,
    NoticeTopic topic,
    NoticeChannel channel, {
    required bool enabled,
  }) async {
    final revision = _revision;
    bool current() =>
        ref.mounted &&
        revision == _revision &&
        identical(sessionKey, ref.read(authControllerProvider).sessionKey);
    final session = ref.read(authControllerProvider);
    if (!current() || !canManageNotices(session)) return NoticeChange.changed;
    final choices = state.asData?.value;
    if (choices == null || choices.saving) return NoticeChange.busy;
    if (!choices.available(topic, channel)) return NoticeChange.denied;
    if (choices.isOn(topic, channel) == enabled) return NoticeChange.saved;
    state = AsyncData(choices.withSaveState(saving: true));
    try {
      final saved = await ref
          .read(notificationRepositoryProvider)
          .set(session, topic, channel, enabled: enabled);
      if (!current()) return NoticeChange.changed;
      state = AsyncData(saved);
      return saved.isOn(topic, channel) == enabled
          ? NoticeChange.saved
          : NoticeChange.denied;
    } on Object {
      if (!current()) return NoticeChange.changed;
      // Fetch the authoritative state after a lost reply or an entitlement change.
      ref.invalidateSelf();
      return NoticeChange.failed;
    }
  }

  Future<NoticeChange> saveQuietHours(
    Object sessionKey,
    QuietHours hours,
  ) async {
    final revision = _revision;
    bool current() =>
        ref.mounted &&
        revision == _revision &&
        identical(sessionKey, ref.read(authControllerProvider).sessionKey);
    final session = ref.read(authControllerProvider);
    if (!current() || !canManageNotices(session)) return NoticeChange.changed;
    final previous = state.asData?.value;
    if (previous == null || previous.saving) return NoticeChange.busy;
    if (!hours.valid || previous.quietHours == null) return NoticeChange.denied;
    if (!previous.quietHoursUnconfirmed && previous.quietHours == hours) {
      return NoticeChange.saved;
    }
    final repository = ref.read(notificationRepositoryProvider);
    state = AsyncData(previous.withSaveState(saving: true));
    NoticeSettings saved;
    try {
      saved = await repository.saveQuietHours(session, hours);
    } on Object {
      if (!current()) return NoticeChange.changed;
      // A timeout may follow a committed write. Keep the editor mounted and
      // reconcile with the server before offering a retry.
      try {
        saved = await repository.load(session);
      } on Object {
        if (!current()) return NoticeChange.changed;
        // The server may already have applied the write. Even restoring the
        // last known value must go through the server until we know for sure.
        state = AsyncData(
          previous.withSaveState(saving: false, quietHoursUnconfirmed: true),
        );
        return NoticeChange.failed;
      }
    }
    if (!current()) return NoticeChange.changed;
    state = AsyncData(saved);
    return saved.quietHours == hours ? NoticeChange.saved : NoticeChange.failed;
  }
}
