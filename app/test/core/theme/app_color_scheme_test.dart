import 'dart:math' as math;

import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  final dark = AppColorScheme.dark();
  final light = AppColorScheme.light();

  group('AppColorScheme.dark', () {
    test('maps every role to its token', () {
      expect(dark.voidColor, AppColors.darkVoid);
      expect(dark.background, AppColors.darkBackground);
      expect(dark.surface, AppColors.darkSurface);
      expect(dark.surfaceMuted, AppColors.darkSurfaceMuted);
      expect(dark.hairline, AppColors.darkHairline);
      expect(dark.border, AppColors.darkBorder);
      expect(dark.textPrimary, AppColors.darkTextPrimary);
      expect(dark.textSecondary, AppColors.darkTextSecondary);
      expect(dark.textTertiary, AppColors.darkTextTertiary);
      expect(dark.brand, AppColors.darkBrand);
      expect(dark.onBrand, AppColors.darkOnBrand);
      expect(dark.premiumGold, AppColors.premiumGoldDark);
      expect(dark.error, AppColors.errorDark);
      expect(dark.success, AppColors.successDark);
    });

    test('the surface ramp climbs from void to muted', () {
      final ramp = [
        dark.voidColor,
        dark.background,
        dark.surface,
        dark.surfaceMuted,
      ].map((c) => c.computeLuminance()).toList();
      for (var i = 0; i < ramp.length - 1; i++) {
        expect(ramp[i], lessThan(ramp[i + 1]));
      }
    });
  });

  group('AppColorScheme.light', () {
    test('maps every role to its token', () {
      expect(light.voidColor, AppColors.lightVoid);
      expect(light.background, AppColors.lightBackground);
      expect(light.surface, AppColors.lightSurface);
      expect(light.surfaceMuted, AppColors.lightSurfaceMuted);
      expect(light.brand, AppColors.lightBrand);
      expect(light.onBrand, AppColors.lightOnBrand);
      expect(light.error, AppColors.errorLight);
      expect(light.success, AppColors.successLight);
    });

    test('cards sit above the page, and muted fills sit below it', () {
      // The reference reading: white cards lifted off a pale ground, with
      // the quiet fills (icon buttons, wells) recessed under it.
      expect(
        light.background.computeLuminance(),
        lessThan(light.surface.computeLuminance()),
      );
      expect(
        light.surfaceMuted.computeLuminance(),
        lessThan(light.background.computeLuminance()),
      );
    });
  });

  group('the two themes are inverses, not variations', () {
    test('emphasis is dark on light and light on dark', () {
      expect(
        light.brand.computeLuminance(),
        lessThan(light.background.computeLuminance()),
        reason: 'in light mode the emphasis block is the dark one',
      );
      expect(
        dark.brand.computeLuminance(),
        greaterThan(dark.background.computeLuminance()),
        reason: 'in dark mode the emphasis block is the pale one',
      );
    });

    test('each brand pairs with a legible onBrand', () {
      for (final scheme in [light, dark]) {
        expect(
          _contrast(scheme.onBrand, scheme.brand),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  group('the interface carries no accent hue', () {
    test('every chrome role is the same hue as the background', () {
      // If a chrome colour ever drifts off the navy, it has become an
      // accent — which is the thing this palette exists to not have.
      for (final scheme in [light, dark]) {
        final base = HSLColor.fromColor(scheme.background).hue;
        for (final role in [
          scheme.surface,
          scheme.surfaceMuted,
          scheme.hairline,
          scheme.border,
          scheme.textPrimary,
          scheme.textSecondary,
          scheme.textTertiary,
          scheme.brand,
        ]) {
          final hsl = HSLColor.fromColor(role);
          // Pure white/black have an arbitrary hue; skip them.
          if (hsl.saturation < 0.02) continue;
          final gap = (hsl.hue - base).abs();
          expect(
            gap > 180 ? 360 - gap : gap,
            lessThan(40),
            reason: 'chrome drifted off the single navy hue',
          );
        }
      }
    });
  });

  test('functional colours stay legible on their own background', () {
    for (final scheme in [light, dark]) {
      expect(_contrast(scheme.error, scheme.background), greaterThan(4.5));
      expect(_contrast(scheme.success, scheme.background), greaterThan(4.5));
      expect(_contrast(scheme.premiumGold, scheme.background), greaterThan(3));
    }
  });

  test('copyWith overrides only the given fields', () {
    final copy = dark.copyWith(background: AppColors.lightBackground);
    expect(copy.background, AppColors.lightBackground);
    expect(copy.surface, dark.surface);
  });

  test('lerp at t=0 and t=1 returns the boundary schemes', () {
    expect(dark.lerp(light, 0).background, dark.background);
    expect(dark.lerp(light, 1).background, light.background);
  });
}
