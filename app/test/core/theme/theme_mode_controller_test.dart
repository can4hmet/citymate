import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _makeContainer({
  Map<String, Object> initial = const {},
}) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  return container;
}

void main() {
  test('follows the device until the user chooses', () async {
    // Someone running their phone in dark mode has already answered this
    // question. Defaulting to light — which this used to do — opened a new
    // app to a white screen in spite of that, which is the app overriding
    // a setting it was given rather than reading it.
    final container = await _makeContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeControllerProvider), ThemeMode.system);
  });

  test('an explicit choice overrides the device', () async {
    // The direction that matters: a stored value has to beat the system
    // default, or picking a theme in the first-run flow would do nothing
    // for anyone whose phone disagreed with them.
    final container = await _makeContainer(initial: {'theme_mode': 'light'});
    addTearDown(container.dispose);

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
  });

  test(
    'falls back to the device when the persisted value is invalid',
    () async {
      final container = await _makeContainer(
        initial: {'theme_mode': 'not_a_real_mode'},
      );
      addTearDown(container.dispose);

      expect(container.read(themeModeControllerProvider), ThemeMode.system);
    },
  );

  test('setThemeMode updates state and persists it', () async {
    final container = await _makeContainer();
    addTearDown(container.dispose);

    await container
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(ThemeMode.dark);

    expect(container.read(themeModeControllerProvider), ThemeMode.dark);
    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getString('theme_mode'), 'dark');
  });

  test('cycle steps light -> dark -> system -> light', () async {
    final container = await _makeContainer(initial: {'theme_mode': 'light'});
    addTearDown(container.dispose);
    final notifier = container.read(themeModeControllerProvider.notifier);

    expect(container.read(themeModeControllerProvider), ThemeMode.light);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.dark);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.system);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.light);
  });
}
