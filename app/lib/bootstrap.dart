import 'package:citymate/app.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Composition root. [SharedPreferences] is awaited once here and injected
/// into the provider graph via override, so [ThemeModeController]'s build()
/// can stay a plain synchronous [Notifier] instead of an [AsyncNotifier]
/// (see theme_mode_controller.dart).
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const CityMateApp(),
    ),
  );
}
