import 'dart:io';

import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Guards the handoff between the platform launch screen and Flutter's
/// first frame.
///
/// Android paints `windowSplashScreenBackground` before the engine exists;
/// [SplashScreen] paints its own ground a moment later. The two live in
/// different languages in different files, so nothing but a test stops
/// them drifting apart — and when they drift, the app opens with the
/// background visibly changing colour. That has now happened twice.
void main() {
  String androidColour(String name) {
    final xml = File(
      'android/app/src/main/res/values/colors.xml',
    ).readAsStringSync();
    final match = RegExp(
      '<color name="$name">#([0-9A-Fa-f]{6})</color>',
    ).firstMatch(xml);
    expect(match, isNotNull, reason: 'no <color name="$name"> in colors.xml');
    return match!.group(1)!.toUpperCase();
  }

  String hexOf(Color color) => color
      .toARGB32()
      .toRadixString(16)
      .padLeft(8, '0')
      .substring(2)
      .toUpperCase();

  test('the Android splash colour is the same colour Flutter paints', () {
    expect(androidColour('splash_ground'), hexOf(AppColors.lightBackground));
  });

  test('every launch theme opts into dark status bar icons', () {
    // The ground is light in both themes because the mark's pin is
    // negative space, so light-on-light status icons would be invisible
    // in the night variant specifically.
    for (final path in const [
      'android/app/src/main/res/values-v31/styles.xml',
      'android/app/src/main/res/values-night-v31/styles.xml',
      'android/app/src/main/res/values/styles.xml',
      'android/app/src/main/res/values-night/styles.xml',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('android:windowLightStatusBar">true<'),
        reason: '$path leaves the status bar icons light on a light splash',
      );
    }
  });

  test('the platform splash draws the same mark the app does', () {
    // The first thing on screen must be the logo, not an empty ground:
    // the engine takes a moment to start, and that moment is otherwise a
    // blank page. The Flutter screen then sizes its mark to match this
    // one, so the hand-over has nothing to see.
    for (final path in const [
      'android/app/src/main/res/values-v31/styles.xml',
      'android/app/src/main/res/values-night-v31/styles.xml',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains(
          'windowSplashScreenAnimatedIcon">@mipmap/ic_launcher_foreground',
        ),
        reason: '$path launches on an empty ground',
      );
    }
  });

  testWidgets('the splash paints the light ground, not a themed one', (
    tester,
  ) async {
    for (final brightness in Brightness.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: const SplashScreen(),
        ),
      );
      await tester.pump();

      // The ground is the Scaffold's own fill now that the light layer
      // above it is a painter with a hole in it; what matters is that the
      // colour is the light one under either brightness.
      final scaffold = tester.widget<Scaffold>(
        find.descendant(
          of: find.byType(SplashScreen),
          matching: find.byType(Scaffold),
        ),
      );
      expect(
        scaffold.backgroundColor,
        AppColors.lightBackground,
        reason: 'splash changed with $brightness — it must not',
      );
    }
  });
}
