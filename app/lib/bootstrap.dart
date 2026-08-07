import 'package:citymate/app.dart';
import 'package:citymate/core/auth/secure_session_storage.dart';
import 'package:citymate/core/config/env_config.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Composition root.
///
/// Everything that needs to exist before the first frame is awaited here
/// and injected into the provider graph as an override, so no provider has
/// to be an [AsyncNotifier] just to wait for start-up. That keeps the
/// widget layer synchronous and, more usefully, keeps the ordering of
/// start-up in one readable place.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Fails now, with a message that says how to fix it, rather than later
  // as a confusing authentication error.
  EnvConfig.assertConfigured();

  final prefs = await SharedPreferences.getInstance();

  await Supabase.initialize(
    url: EnvConfig.supabaseUrl,
    publishableKey: EnvConfig.supabasePublishableKey,
    // §1.8: the refresh token belongs in the Keystore/Keychain, not in the
    // SharedPreferences file supabase_flutter uses by default.
    authOptions: const FlutterAuthClientOptions(
      localStorage: SecureSessionStorage(),
    ),
  );

  final authRepository = SupabaseAuthRepository(Supabase.instance.client);

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authRepositoryProvider.overrideWithValue(authRepository),
      ],
      child: const CityMateApp(),
    ),
  );
}
