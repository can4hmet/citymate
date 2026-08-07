/// Build-time configuration.
///
/// Values arrive through `--dart-define`, never through a bundled `.env`
/// file. A file added to `assets:` ships inside the APK and can be read
/// straight out of it with `unzip`, which is exactly the "no secret is
/// embedded in client code" rule CLAUDE.md §1.8 sets out. `--dart-define`
/// values are compiled in, which is not secrecy either — but the only
/// value we compile in is the publishable key, which is *designed* to be
/// public and is useless without the row level security that guards it.
///
/// The secret key never appears in this project in any form.
abstract final class EnvConfig {
  const EnvConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  /// Supabase's publishable key (formerly the "anon" key). Safe in a
  /// client: every request it makes is still subject to RLS.
  static const String supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty;

  /// Fails loudly at start-up rather than at the first network call, so a
  /// misconfigured build is obvious in seconds instead of surfacing later
  /// as a confusing auth error.
  static void assertConfigured() {
    if (isConfigured) return;
    throw StateError(
      'SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY tanımlı değil.\n'
      'Uygulamayı şu şekilde çalıştırın:\n'
      '  flutter run --dart-define-from-file=../dart_define.json\n'
      'Bu dosya .env değerlerinden üretilir; ikisi de git dışıdır.',
    );
  }
}
