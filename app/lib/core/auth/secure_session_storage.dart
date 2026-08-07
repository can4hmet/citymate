import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps the Supabase session in the platform's secure store.
///
/// `supabase_flutter` persists the session with SharedPreferences by
/// default. On Android that is an app-private XML file — private until the
/// device is rooted or the app is backed up, at which point the refresh
/// token is readable plain text. CLAUDE.md §1.8 is specific: "Oturum
/// anahtarları ve kişisel veriler cihazın güvenli alanında saklanır", so
/// the default is not good enough.
///
/// This routes the session through the Android Keystore / iOS Keychain
/// instead. The token still lives on the device — it has to, or the user
/// signs in on every launch — but it is now encrypted with a key the app
/// cannot export.
///
/// `encryptedSharedPreferences: true` moves Android off the plain XML file
/// onto AndroidX EncryptedSharedPreferences, which encrypts both keys and
/// values with a Keystore-held master key and keeps the result out of
/// auto-backup.
///
/// The package is pinned to 9.x rather than the current 11.x: 11 compiles
/// against Android SDK 37, which is not installable in this environment
/// and blocks every device build. Worth revisiting once SDK 37 is
/// available — 11 makes the same protection the default.
///
/// iOS is pinned to `first_unlock` rather than the package default. The
/// default (`unlocked`) makes the session unreadable while the phone is
/// locked, which would break background token refresh; `first_unlock`
/// still refuses to hand the token over on a device that has not been
/// unlocked since boot, so a seized powered-off phone yields nothing.
class SecureSessionStorage extends LocalStorage {
  const SecureSessionStorage();

  static const _key = 'citymate.supabase.session';

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() => _storage.containsKey(key: _key);

  @override
  Future<String?> accessToken() => _storage.read(key: _key);

  @override
  Future<void> persistSession(String persistSessionString) =>
      _storage.write(key: _key, value: persistSessionString);

  @override
  Future<void> removePersistedSession() => _storage.delete(key: _key);
}
