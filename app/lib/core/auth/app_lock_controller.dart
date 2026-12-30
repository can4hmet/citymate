import 'dart:async';

import 'package:citymate/core/auth/app_lock_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

final appLockServiceProvider = Provider<AppLockService?>((ref) => null);
final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(
      AppLockController.new,
    );

@immutable
class AppLockState {
  const AppLockState({
    this.enabled = false,
    this.locked = false,
    this.busy = false,
    this.loading = false,
    this.readFailed = false,
    this.message,
  });

  final bool enabled;
  final bool locked;
  final bool busy;
  final bool loading;
  final bool readFailed;
  final String? message;
}

class AppLockController extends Notifier<AppLockState> {
  bool _foreground = true;
  int _generation = 0;
  Completer<void>? _resume;

  @override
  AppLockState build() {
    if (ref.watch(appLockServiceProvider) == null) return const AppLockState();
    unawaited(Future<void>.microtask(load));
    return const AppLockState(loading: true);
  }

  Future<void> load() async {
    if (!ref.mounted || state.busy || (!state.loading && !state.readFailed)) {
      return;
    }
    final service = ref.read(appLockServiceProvider);
    if (service == null) return;
    state = const AppLockState(loading: true, busy: true);
    try {
      final enabled = await service.read();
      if (ref.mounted) state = AppLockState(enabled: enabled, locked: enabled);
    } on Object {
      if (ref.mounted) state = const AppLockState(readFailed: true);
    }
  }

  void lifecycle(AppLifecycleState event) {
    _foreground = event == AppLifecycleState.resumed;
    if (_foreground) {
      _resume?.complete();
      _resume = null;
      return;
    }
    // A system prompt may briefly make the app inactive. A real background
    // transition invalidates even a delayed successful platform response.
    if (event != AppLifecycleState.inactive) _generation++;
    if (state.enabled && !state.locked) {
      state = AppLockState(enabled: true, locked: true, busy: state.busy);
    }
  }

  Future<void> unlock() async {
    if (state.locked) await _verify();
  }

  Future<void> setEnabled({required bool value}) async {
    if (!state.locked && value != state.enabled) await _verify(setting: value);
  }

  Future<void> _verify({bool? setting}) async {
    if (state.busy || state.loading || state.readFailed || !_foreground) return;
    final service = ref.read(appLockServiceProvider);
    if (service == null) {
      _finish('Bu cihazda ekran kilidi kullanılamıyor.');
      return;
    }
    final generation = _generation;
    state = AppLockState(
      enabled: state.enabled,
      locked: state.locked,
      busy: true,
    );
    try {
      final verified = await service.authenticate(switch (setting) {
        true => 'Uygulama kilidini etkinleştirmek için kimliğini doğrula.',
        false => 'Uygulama kilidini kapatmak için kimliğini doğrula.',
        null => 'CityMate’i açmak için kimliğini doğrula.',
      });
      if (!ref.mounted) return;
      if (verified && !_foreground && generation == _generation) {
        // Face ID may return just before the resumed lifecycle event.
        final resume = _resume = Completer<void>();
        await resume.future.timeout(
          const Duration(seconds: 1),
          onTimeout: () {},
        );
        _resume = null;
      }
      if (!ref.mounted) return;
      if (!verified || !_foreground || generation != _generation) {
        _finish('Doğrulama tamamlanmadı. Tekrar dene.');
        return;
      }
    } on LocalAuthException catch (error) {
      _finish(switch (error.code) {
        LocalAuthExceptionCode.noCredentialsSet ||
        LocalAuthExceptionCode.noBiometricsEnrolled ||
        LocalAuthExceptionCode.noBiometricHardware =>
          'Telefon ayarlarından bir ekran kilidi belirleyip tekrar dene.',
        LocalAuthExceptionCode.temporaryLockout ||
        LocalAuthExceptionCode.biometricLockout =>
          'Doğrulama geçici olarak kilitlendi. Bir süre sonra tekrar dene.',
        LocalAuthExceptionCode.userCanceled ||
        LocalAuthExceptionCode.systemCanceled => 'Doğrulama iptal edildi.',
        _ => 'Cihaz doğrulaması yapılamadı. Tekrar dene.',
      });
      return;
    } on Object {
      _finish('Cihaz doğrulaması yapılamadı. Tekrar dene.');
      return;
    }

    if (setting == null) {
      state = const AppLockState(enabled: true);
      return;
    }
    try {
      await service.write(enabled: setting);
      if (await service.read() != setting) throw const FormatException();
      if (ref.mounted) {
        state = AppLockState(
          enabled: setting,
          locked: setting && (!_foreground || generation != _generation),
        );
      }
    } on Object {
      // A platform write may have succeeded before returning an error.
      // Shield the navigator until a new read tells us what persisted.
      if (ref.mounted) {
        state = const AppLockState(
          readFailed: true,
          message: 'Kilit ayarı kaydedilemedi.',
        );
      }
    }
  }

  void _finish(String message) {
    if (!ref.mounted) return;
    state = AppLockState(
      enabled: state.enabled,
      locked: state.locked,
      message: message,
    );
  }
}
