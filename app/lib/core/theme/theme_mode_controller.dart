import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _prefsKey = 'theme_mode';

/// Must be overridden in the root [ProviderScope] with the awaited
/// [SharedPreferences] instance (see bootstrap.dart). Left unimplemented
/// here so a missing override fails loudly instead of silently using the
/// wrong store.
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in ProviderScope',
  );
});

/// Persisted theme-mode selection. Defaults to [ThemeMode.dark] per
/// CLAUDE.md §10 ("Varsayılan koyu mod") — a deliberate reading of that
/// wording as "dark unless the user opts into light," not "follow system."
final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.getString(_prefsKey);
    if (stored == null) return ThemeMode.dark;
    return ThemeMode.values.asNameMap()[stored] ?? ThemeMode.dark;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_prefsKey, mode.name);
  }

  Future<void> cycle() async {
    final next = switch (state) {
      ThemeMode.dark => ThemeMode.light,
      ThemeMode.light => ThemeMode.system,
      ThemeMode.system => ThemeMode.dark,
    };
    await setThemeMode(next);
  }
}
