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
/// Android takes the package default: as of flutter_secure_storage 11 that
/// is AES-GCM data encryption under a Keystore-wrapped RSA key, which is
/// what the old `encryptedSharedPreferences: true` flag used to opt into.
/// The flag is gone in 11 because the protection became the default, not
/// because it was dropped.
///
/// iOS is pinned to `first_unlock` rather than the package default. The
/// default (`unlocked`) makes the session unreadable while the phone is
/// locked, which would break background token refresh; `first_unlock`
/// still refuses to hand the token over on a device that has not been
/// unlocked since boot, so a seized powered-off phone yields nothing.
class SecureSessionStorage extends LocalStorage implements GotrueAsyncStorage {
  const SecureSessionStorage();

  static const _key = 'citymate.supabase.session';

  static const _storage = FlutterSecureStorage(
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

  // The verifier must survive switching to the mail app and back, even
  // if the OS restarts CityMate. Keep it separate from signed-in sessions.
  String _pkceKey(String key) => 'citymate.supabase.pkce.$key';

  @override
  Future<String?> getItem({required String key}) =>
      _storage.read(key: _pkceKey(key));

  @override
  Future<void> setItem({required String key, required String value}) =>
      _storage.write(key: _pkceKey(key), value: value);

  @override
  Future<void> removeItem({required String key}) async {
    try {
      await _storage.delete(key: _pkceKey(key));
    } on Object {
      // GoTrue awaits this before publishing sign-out and revoking the
      // session. A local cleanup failure must not prevent either operation.
      try {
        await _storage.write(key: _pkceKey(key), value: '');
      } on Object {
        // The secure store itself is unavailable. Never log its contents.
      }
    }
  }
}
