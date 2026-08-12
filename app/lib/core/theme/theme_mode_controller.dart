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

/// Persisted theme-mode selection.
///
/// **Until the user chooses, the device decides.** Someone who runs their
/// phone in dark mode has already answered this question, and opening a
/// new app to a white screen is the app ignoring an answer it was given.
/// So the value before any explicit choice is [ThemeMode.system], and the
/// first-run flow's theme step starts on it: it is a real preselection,
/// not a placeholder, and someone who agrees can simply carry on.
///
/// Light is still the theme the *product is designed in* (§10) — that
/// governs which ground design decisions are made against, and is a
/// separate matter from which one a given phone opens in. An earlier
/// version conflated the two and defaulted to light, which quietly
/// overrode a system setting the user had deliberately set.
final themeModeControllerProvider =
    NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    final stored = prefs.getString(_prefsKey);
    if (stored == null) return ThemeMode.system;
    return ThemeMode.values.asNameMap()[stored] ?? ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_prefsKey, mode.name);
  }

  Future<void> cycle() async {
    final next = switch (state) {
      ThemeMode.light => ThemeMode.dark,
      ThemeMode.dark => ThemeMode.system,
      ThemeMode.system => ThemeMode.light,
    };
    await setThemeMode(next);
  }
}
