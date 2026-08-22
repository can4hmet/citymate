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

  /// The instructions a misconfigured build shows.
  ///
  /// Kept next to the values it is about rather than in the widget that
  /// renders it: when a define is renamed, the message that names it is
  /// then in the file being edited.
  static const String missingConfigurationMessage =
      'SUPABASE_URL ve SUPABASE_PUBLISHABLE_KEY tanımlı değil.\n\n'
      'Uygulamayı şu şekilde başlatın:\n'
      'flutter run --dart-define-from-file=../dart_define.json\n\n'
      'VS Code kullanıyorsanız F5 yerine "CityMate (debug)" '
      'yapılandırmasını seçin.';
}
