import 'dart:async';

import 'package:citymate/features/settings/data/notification_device.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const os = MethodChannel('flutter.baseflow.com/permissions/methods');
  const bridge = MethodChannel('citymate/notifications');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final permission = Permission.notification.value;
  late NotificationDevice device;
  late List<String> calls;
  late PermissionStatus status;
  late PermissionStatus requested;
  late String native;
  late Completer<void>? wait;
  setUp(() {
    device = NotificationDevice();
    calls = [];
    status = PermissionStatus.denied;
    requested = PermissionStatus.granted;
    native = 'accepted';
    wait = null;
    messenger
      ..setMockMethodCallHandler(os, (call) async {
        calls.add(call.method);
        switch (call.method) {
          case 'requestPermissions':
            expect(call.arguments, [permission]);
            return {permission: requested.index};
          case 'checkPermissionStatus':
            expect(call.arguments, permission);
            return status.index;
          case 'openAppSettings':
            return true;
          default:
            throw UnimplementedError();
        }
      })
      ..setMockMethodCallHandler(bridge, (call) async {
        calls.add(call.method);
        expect(call.arguments, isNull);
        if (call.method == 'openChannel') return true;
        if (wait != null) await wait!.future;
        if (native == 'error') throw PlatformException(code: 'failed');
        return native;
      });
  });
  tearDown(() {
    messenger
      ..setMockMethodCallHandler(os, null)
      ..setMockMethodCallHandler(bridge, null);
  });
  test(
    'a tap requests only notification permission and posts a local test',
    () async {
      expect(await device.sendTest(), TestNotice.accepted);
      expect(calls, [
        'checkPermissionStatus',
        'requestPermissions',
        'sendTest',
      ]);
    },
  );
  test(
    'refusal never posts, permanent refusal does not prompt a second time',
    () async {
      requested = PermissionStatus.denied;
      expect(await device.sendTest(), TestNotice.blocked);
      status = PermissionStatus.permanentlyDenied;
      expect(await device.sendTest(), TestNotice.blocked);
      expect(await device.openSettings(channel: false), isTrue);
      expect(calls, [
        'checkPermissionStatus',
        'requestPermissions',
        'checkPermissionStatus',
        'openAppSettings',
      ]);
    },
  );
  test(
    'a disabled Android channel opens channel settings, not a new channel',
    () async {
      status = PermissionStatus.granted;
      native = 'channelBlocked';
      expect(await device.sendTest(), TestNotice.channelBlocked);
      expect(await device.openSettings(channel: true), isTrue);
      expect(calls, ['checkPermissionStatus', 'sendTest', 'openChannel']);
    },
  );
  test('quiet delivery and failures are distinguished from a banner', () async {
    status = PermissionStatus.provisional;
    native = 'quiet';
    expect(await device.sendTest(), TestNotice.quiet);
    native = 'blocked';
    expect(await device.sendTest(), TestNotice.blocked);
    for (final result in ['error', 'other']) {
      native = result;
      expect(await device.sendTest(), TestNotice.failed);
    }
  });
  test(
    'concurrent attempts cannot create a second system notification',
    () async {
      status = PermissionStatus.granted;
      wait = Completer<void>();
      final first = device.sendTest();
      expect(await device.sendTest(), TestNotice.busy);
      wait!.complete();
      expect(await first, TestNotice.accepted);
      expect(calls, ['checkPermissionStatus', 'sendTest']);
    },
  );
}
