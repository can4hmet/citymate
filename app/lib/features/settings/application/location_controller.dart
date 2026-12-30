import 'dart:async';

import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/settings/data/location_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:citymate/features/settings/data/location_repository.dart'
    show LocationAccess;

final NotifierProvider<LocationController, LocationState>
locationControllerProvider =
    NotifierProvider.autoDispose<LocationController, LocationState>(
      LocationController.new,
    );

/// This is the only input to the native location layer. A saved preference
/// never substitutes for permission on this phone.
final Provider<bool> mapLocationVisibleProvider = Provider.autoDispose<bool>((
  ref,
) {
  final lock = ref.watch(appLockControllerProvider);
  if (lock.locked || lock.loading || lock.readFailed) return false;
  final status = ref.watch(locationControllerProvider);
  return (status.enabled ?? false) &&
      !status.busy &&
      !status.failed &&
      status.access == LocationAccess.granted &&
      (status.serviceEnabled ?? false);
});

@immutable
class LocationState {
  const LocationState({
    this.guest = false,
    this.enabled,
    this.busy = false,
    this.saving = false,
    this.failed = false,
    this.serviceEnabled,
    this.access = LocationAccess.unknown,
    this.message,
  });
  final bool guest;
  final bool? enabled;
  final bool busy;
  final bool saving;
  final bool failed;
  final bool? serviceEnabled;
  final LocationAccess access;
  final String? message;
}

enum _Action { refresh, save, request, settings }

class LocationController extends Notifier<LocationState> {
  int _generation = 0;
  bool _foreground = true;
  bool _refreshPending = false;

  bool _allowed(AuthState session) =>
      session.isResolved &&
      !session.requiresPasswordReset &&
      !session.requiresSecondFactor &&
      !session.needsRegistration;

  @override
  LocationState build() {
    final generation = ++_generation;
    final repository = ref.watch(locationRepositoryProvider);
    if (repository == null) return const LocationState(failed: true);
    final session = ref.watch(authControllerProvider);
    if (!_allowed(session)) {
      return const LocationState(failed: true);
    }
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null ||
        binding.lifecycleState == AppLifecycleState.resumed;
    _refreshPending = false;
    final listener = AppLifecycleListener(onStateChange: _lifecycle);
    ref.onDispose(listener.dispose);
    unawaited(
      Future<void>.microtask(() async {
        if (ref.mounted && generation == _generation) await refresh();
      }),
    );
    return LocationState(guest: session is AuthGuest);
  }

  void _lifecycle(AppLifecycleState event) {
    _foreground = event == AppLifecycleState.resumed;
    if (_foreground) {
      if (state.busy) {
        _refreshPending = true;
      } else {
        unawaited(refresh());
      }
    } else {
      // Never reuse a previous grant while away or on the first frame back.
      state = LocationState(
        guest: state.guest,
        enabled: state.enabled,
        busy: state.busy,
        saving: state.saving,
        failed: state.failed,
      );
    }
  }

  Future<void> refresh() => _run(_Action.refresh);
  Future<void> setEnabled({required bool value}) async {
    // A return to the map must observe the pending change rather than
    // creating a new provider that could read the pre-write value.
    final pending = ref.keepAlive();
    try {
      await _run(_Action.save, value: value);
    } finally {
      pending.close();
    }
  }

  Future<void> requestPermission() => _run(_Action.request);
  Future<void> openSettings() => _run(_Action.settings);

  Future<void> _run(_Action action, {bool? value}) async {
    if (!_foreground || state.busy) return;
    final saving = action == _Action.save;
    if (saving && (state.enabled == null || state.enabled == value)) return;
    final repository = ref.read(locationRepositoryProvider);
    if (repository == null) return;
    final session = ref.read(authControllerProvider);
    if (!_allowed(session)) return;
    final device = ref.read(locationDeviceProvider);
    final generation = _generation;
    final previous = state;
    state = LocationState(
      guest: previous.guest,
      enabled: previous.enabled,
      access: previous.access,
      serviceEnabled: previous.serviceEnabled,
      busy: true,
      saving: saving,
    );
    String? message;
    var enabled = previous.enabled;
    try {
      if (saving) {
        enabled = await repository.write(session, enabled: value!);
      } else if (action == _Action.refresh) {
        enabled = await repository.read(session);
      }
    } on Object {
      enabled = null;
      message = saving
          ? 'Tercihin kaydedildiği doğrulanamadı. Tekrar dene.'
          : 'Konum tercihin alınamadı. Tekrar dene.';
    }
    if (!ref.mounted || generation != _generation) return;
    var access = LocationAccess.unknown;
    bool? service;
    try {
      if (action == _Action.settings && !await device.openSettings()) {
        message =
            'Uygulama ayarları açılamadı. Telefonun ayarlarından CityMate’i seç.';
      }
      access = await device.access(request: action == _Action.request);
      service = await device.serviceEnabled();
    } on Object {
      message ??= 'Telefonun konum ayarları okunamadı. Tekrar dene.';
    }
    if (!ref.mounted || generation != _generation) return;
    state = LocationState(
      guest: previous.guest,
      enabled: enabled,
      failed: enabled == null,
      access: _foreground ? access : LocationAccess.unknown,
      serviceEnabled: _foreground ? service : null,
      message: message,
    );
    if (_refreshPending) {
      _refreshPending = false;
      if (_foreground) await refresh();
    }
  }
}
