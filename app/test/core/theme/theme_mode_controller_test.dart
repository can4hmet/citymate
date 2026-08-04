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
  test('defaults to dark mode when nothing persisted', () async {
    final container = await _makeContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeControllerProvider), ThemeMode.dark);
  });

  test('loads persisted theme mode on start', () async {
    final container = await _makeContainer(
      initial: {'theme_mode': 'light'},
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
  });

  test('falls back to dark when persisted value is invalid', () async {
    final container = await _makeContainer(
      initial: {'theme_mode': 'not_a_real_mode'},
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeControllerProvider), ThemeMode.dark);
  });

  test('setThemeMode updates state and persists it', () async {
    final container = await _makeContainer();
    addTearDown(container.dispose);

    await container
        .read(themeModeControllerProvider.notifier)
        .setThemeMode(ThemeMode.light);

    expect(container.read(themeModeControllerProvider), ThemeMode.light);
    final prefs = container.read(sharedPreferencesProvider);
    expect(prefs.getString('theme_mode'), 'light');
  });

  test('cycle steps dark -> light -> system -> dark', () async {
    final container = await _makeContainer();
    addTearDown(container.dispose);
    final notifier = container.read(themeModeControllerProvider.notifier);

    expect(container.read(themeModeControllerProvider), ThemeMode.dark);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.light);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.system);

    await notifier.cycle();
    expect(container.read(themeModeControllerProvider), ThemeMode.dark);
  });
}
