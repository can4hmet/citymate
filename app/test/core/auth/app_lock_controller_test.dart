import 'dart:async';

import 'package:citymate/core/auth/app_lock_controller.dart';
import 'package:citymate/core/auth/app_lock_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_auth/local_auth.dart';

class _Device implements AppLockService {
  bool stored = false;
  bool offline = false;
  bool readOnly = false;
  bool accept = true;
  int prompts = 0;
  int writes = 0;
  LocalAuthExceptionCode? error;
  Completer<bool>? pending;
  Completer<void>? saving;

  @override
  Future<bool> read() async {
    if (offline) throw StateError('private platform detail');
    return stored;
  }

  @override
  Future<void> write({required bool enabled}) async {
    writes++;
    await saving?.future;
    if (!readOnly) stored = enabled;
  }

  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    if (error case final code?) {
      throw LocalAuthException(
        code: code,
        description: 'private platform detail',
      );
    }
    return pending?.future ?? Future.value(accept);
  }
}

void main() {
  final provider = appLockControllerProvider;
  late _Device device;
  late ProviderContainer container;
  AppLockController getController() => container.read(provider.notifier);
  AppLockState current() => container.read(provider);

  setUp(() {
    device = _Device();
    container = ProviderContainer.test(
      overrides: [appLockServiceProvider.overrideWithValue(device)],
    );
  });

  Future<void> bootLocked() async {
    device.stored = true;
    expect(current().loading, isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(current().locked, isTrue);
    expect(device.prompts, 0);
  }

  test('The secure store retains only the switch between launches', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final service = PlatformAppLockService();
    expect(await service.read(), isFalse);
    await service.write(enabled: true);
    expect(await PlatformAppLockService().read(), isTrue);
    await service.write(enabled: false);
    expect(await service.read(), isFalse);
    FlutterSecureStorage.setMockInitialValues({
      'citymate.device.lock.v1': 'invalid',
    });
    await expectLater(service.read(), throwsFormatException);
  });

  test('Read failure blocks access until a successful retry', () async {
    device
      ..offline = true
      ..stored = true;
    current();
    await Future<void>.delayed(Duration.zero);
    expect(current().readFailed, isTrue);
    await getController().setEnabled(value: true);
    expect(device.prompts, 0);
    device.offline = false;
    await getController().load();
    expect(current().locked, isTrue);
    await getController().setEnabled(value: false);
    expect(device.stored, isTrue);
    expect(device.prompts, 0);
  });

  test(
    'Both changes require verification. Unlock never changes storage',
    () async {
      current();
      await Future<void>.delayed(Duration.zero);
      device.accept = false;
      await getController().setEnabled(value: true);
      expect(device.writes, 0);
      device.accept = true;
      await getController().setEnabled(value: true);
      expect(current().enabled, isTrue);
      expect(device.stored, isTrue);
      getController()
        ..lifecycle(AppLifecycleState.inactive)
        ..lifecycle(AppLifecycleState.resumed);
      expect(current().locked, isTrue);
      await getController().unlock();
      expect(current().locked, isFalse);
      expect(device.writes, 1);
      device.accept = false;
      await getController().setEnabled(value: false);
      expect(device.stored, isTrue);
      device.accept = true;
      await getController().setEnabled(value: false);
      expect(current().enabled, isFalse);
      expect(device.stored, isFalse);
      expect(device.prompts, 5);
      getController().lifecycle(AppLifecycleState.paused);
      expect(current().locked, isFalse);
    },
  );

  test('An unconfirmed save fails closed, retry re-reads the device', () async {
    await bootLocked();
    await getController().unlock();
    device.readOnly = true;
    await getController().setEnabled(value: false);
    expect(current().readFailed, isTrue);
    await getController().load();
    expect(current().locked, isTrue);
  });

  test(
    'Prompt can finish just before iOS resumes, without a second prompt',
    () async {
      await bootLocked();
      device.pending = Completer<bool>();
      final result = getController().unlock();
      await getController().unlock();
      getController().lifecycle(AppLifecycleState.inactive);
      device.pending!.complete(true);
      await Future<void>.delayed(Duration.zero);
      expect(current().locked, isTrue);
      getController().lifecycle(AppLifecycleState.resumed);
      await result;
      expect(current().locked, isFalse);
      expect(device.prompts, 1);
    },
  );

  test('Backgrounding invalidates even late successful callbacks', () async {
    await bootLocked();
    device.pending = Completer<bool>();
    final result = getController().unlock();
    getController()
      ..lifecycle(AppLifecycleState.hidden)
      ..lifecycle(AppLifecycleState.paused);
    await getController().unlock();
    getController().lifecycle(AppLifecycleState.resumed);
    device.pending!.complete(true);
    await result;
    expect(current().locked, isTrue);
    expect(current().busy, isFalse);
    expect(device.prompts, 1);
  });

  test('Backgrounding during the write still locks the device', () async {
    current();
    await Future<void>.delayed(Duration.zero);
    device.saving = Completer<void>();
    final result = getController().setEnabled(value: true);
    await Future<void>.delayed(Duration.zero);
    getController()
      ..lifecycle(AppLifecycleState.paused)
      ..lifecycle(AppLifecycleState.resumed);
    device.saving!.complete();
    await result;
    expect(current().locked, isTrue);
    expect(device.stored, isTrue);
  });

  for (final code in [
    LocalAuthExceptionCode.noCredentialsSet,
    LocalAuthExceptionCode.userCanceled,
    LocalAuthExceptionCode.temporaryLockout,
    LocalAuthExceptionCode.deviceError,
  ]) {
    test(
      'Platform $code keeps content locked and hides technical details',
      () async {
        await bootLocked();
        device.error = code;
        await getController().unlock();
        expect(current().message, isNotEmpty);
        expect(current().message, isNot(contains('private')));
        expect(current().locked, isTrue);
        expect(current().busy, isFalse);
        expect(device.writes, 0);
      },
    );
  }
}
