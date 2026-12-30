import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

abstract interface class AppLockService {
  Future<bool> read();
  Future<void> write({required bool enabled});
  Future<bool> authenticate(String reason);
}

/// A device-level preference. The OS retains the credentials. Neither a
/// Supabase sign-out nor a session-store reset should remove this switch.
class PlatformAppLockService implements AppLockService {
  static const _key = 'citymate.device.lock.v1';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: 'citymate_lock',
      resetOnError: false,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  final _auth = LocalAuthentication();

  @override
  Future<bool> read() async => switch (await _storage.read(key: _key)) {
    null || '0' => false,
    '1' => true,
    _ => throw const FormatException(),
  };

  @override
  Future<void> write({required bool enabled}) =>
      _storage.write(key: _key, value: enabled ? '1' : '0');

  @override
  Future<bool> authenticate(String reason) => _auth.authenticate(
    localizedReason: reason,
    authMessages: const [
      AndroidAuthMessages(
        signInTitle: 'CityMate',
        signInHint: '',
        cancelButton: 'Vazgeç',
      ),
      IOSAuthMessages(
        cancelButton: 'Vazgeç',
        localizedFallbackTitle: 'Cihaz şifresini kullan',
      ),
    ],
  );
}
