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
      expect(dark.brand, AppColors.brand);
      expect(dark.onBrand, AppColors.onBrand);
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
      expect(light.brand, AppColors.brand);
      expect(light.onBrand, AppColors.onBrand);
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

  group('the neutrals are inverses; the brand is not', () {
    test('background, surface and text all flip between themes', () {
      // A neutral role is defined by inverting; if it read the same in
      // both themes it would not be doing its job.
      expect(light.background, isNot(dark.background));
      expect(light.surface, isNot(dark.surface));
      expect(light.textPrimary, isNot(dark.textPrimary));
    });

    test('brand is the one role that stays fixed', () {
      // Deliberate, not an oversight: the brand is read off the mark
      // (city mate icon.jpeg), and the mark does not repaint itself when
      // the system theme changes. Every other role in this file inverts;
      // this is the single, named exception.
      expect(light.brand, dark.brand);
      expect(light.onBrand, dark.onBrand);
    });

    test('onBrand is legible on brand in both themes', () {
      for (final scheme in [light, dark]) {
        expect(
          _contrast(scheme.onBrand, scheme.brand),
          greaterThanOrEqualTo(4.5),
        );
      }
    });
  });

  group('the neutrals share one hue family; the brand is a deliberate '
      'departure from it', () {
    test('background, surface, hairline, border and text stay within one '
        'hue family', () {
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
        ]) {
          final hsl = HSLColor.fromColor(role);
          if (hsl.saturation < 0.02) continue; // pure white/black: no hue
          final gap = (hsl.hue - base).abs();
          expect(
            gap > 180 ? 360 - gap : gap,
            lessThan(40),
            reason: 'a neutral role drifted off the quiet hue family',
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
