import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart' as os;

final notificationDeviceProvider = Provider<NotificationDevice>(
  (ref) => NotificationDevice(),
);

enum TestNotice { accepted, quiet, blocked, channelBlocked, failed, busy }

/// A deliberate local test. No account, network, recipient or message payload.
/// Acceptance by the OS doesn't guarantee a banner in Focus / Do Not Disturb.
class NotificationDevice {
  static const _native = MethodChannel('citymate/notifications');
  bool _posting = false;

  Future<TestNotice> sendTest() async {
    if (_posting) return TestNotice.busy;
    _posting = true;
    try {
      const permission = os.Permission.notification;
      var status = await permission.status;
      if (status.isDenied) status = await permission.request();
      if (!status.isGranted && !status.isProvisional) return TestNotice.blocked;
      final result = await _native
          .invokeMethod<String>('sendTest')
          .timeout(const Duration(seconds: 10));
      return switch (result) {
        'accepted' => TestNotice.accepted,
        'quiet' => TestNotice.quiet,
        'blocked' => TestNotice.blocked,
        'channelBlocked' => TestNotice.channelBlocked,
        _ => TestNotice.failed,
      };
    } on Object {
      return TestNotice.failed;
    } finally {
      _posting = false;
    }
  }

  Future<bool> openSettings({required bool channel}) async {
    if (channel) {
      try {
        if (await _native.invokeMethod<bool>('openChannel') ?? false) {
          return true;
        }
      } on Object {
        // Older Android builds may only expose application settings.
      }
    }
    try {
      return await os.openAppSettings();
    } on Object {
      return false;
    }
  }
}
