import 'dart:math' as math;

import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG relative-luminance contrast between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = math.max(la, lb);
  final lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

/// How far apart two colours sit in hue, in degrees, the short way round.
double hueGap(Color a, Color b) {
  final ha = HSLColor.fromColor(a).hue;
  final hb = HSLColor.fromColor(b).hue;
  final raw = (ha - hb).abs();
  return raw > 180 ? 360 - raw : raw;
}

/// These lock in the *rules* the palette was derived from, not the specific
/// hex values — a later hand-picked colour dropped into a family would
/// break them, which is the point. The faults they guard against were all
/// real in the original spec palette: a 3.06x luminance spread across
/// categories, and two families colliding with the brand.
void main() {
  final dark = AppColorScheme.dark();
  final light = AppColorScheme.light();

  group('category pins carry equal visual weight', () {
    for (final (name, scheme) in [('dark', dark), ('light', light)]) {
      test('in $name mode the luminance spread stays under 1.3x', () {
        final lums = scheme.categories.all
            .map((c) => c.computeLuminance())
            .toList();
        final spread = lums.reduce(math.max) / lums.reduce(math.min);
        expect(
          spread,
          lessThan(1.3),
          reason:
              'No category may outshout its siblings. The original '
              'Tailwind-derived set measured 3.06x.',
        );
      });
    }
  });

  group('transit lines carry equal visual weight', () {
    for (final (name, scheme) in [('dark', dark), ('light', light)]) {
      test('in $name mode the luminance spread stays under 1.3x', () {
        final lums = scheme.transit.all
            .map((c) => c.computeLuminance())
            .toList();
        expect(lums.reduce(math.max) / lums.reduce(math.min), lessThan(1.3));
      });
    }
  });

  test('transit sits calmer than the pins it shares a map with', () {
    // A line covers far more area than a pin, so it must not compete.
    final pinAvg =
        dark.categories.all
            .map((c) => HSLColor.fromColor(c).saturation)
            .reduce((a, b) => a + b) /
        dark.categories.all.length;
    final lineAvg =
        dark.transit.all
            .map((c) => HSLColor.fromColor(c).saturation)
            .reduce((a, b) => a + b) /
        dark.transit.all.length;
    expect(lineAvg, lessThan(pinAvg));
  });

  group('every category is tellable from every other', () {
    test('hues sit at least 30 degrees apart', () {
      const all = BusinessCategory.values;
      for (var i = 0; i < all.length; i++) {
        for (var j = i + 1; j < all.length; j++) {
          final gap = hueGap(
            dark.categories.of(all[i]),
            dark.categories.of(all[j]),
          );
          expect(
            gap,
            greaterThan(30),
            reason:
                '${all[i].name} and ${all[j].name} are only '
                '${gap.toStringAsFixed(1)}° apart',
          );
        }
      }
    });
  });

  group('no family collides with the brand', () {
    test('no category shares the brand red or the premium gold hue', () {
      // Pharmacy used to sit 11° from the brand red, and restaurant 1.1°
      // from the premium gold — a paid-feature badge and a restaurant pin
      // were effectively the same colour.
      for (final category in BusinessCategory.values) {
        final pin = dark.categories.of(category);
        expect(
          hueGap(pin, dark.brandPrimary),
          greaterThan(12),
          reason: '${category.name} is too close to the brand red',
        );
        expect(
          hueGap(pin, dark.premiumGold),
          greaterThan(12),
          reason: '${category.name} is too close to the premium gold',
        );
      }
    });
  });

  group('everything stays legible on its own background', () {
    test('category pins clear 3:1 against the background in both themes', () {
      for (final category in BusinessCategory.values) {
        expect(
          contrast(dark.categories.of(category), dark.background),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(light.categories.of(category), light.background),
          greaterThanOrEqualTo(3),
        );
      }
    });

    test('transit lines clear 3:1 against the background in both themes', () {
      for (final mode in TransitMode.values) {
        expect(
          contrast(dark.transit.of(mode), dark.background),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrast(light.transit.of(mode), light.background),
          greaterThanOrEqualTo(3),
        );
      }
    });

    test('body text clears 4.5:1 and tertiary text clears 3:1', () {
      for (final scheme in [dark, light]) {
        expect(
          contrast(scheme.textPrimary, scheme.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.textSecondary, scheme.background),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrast(scheme.textTertiary, scheme.background),
          greaterThanOrEqualTo(3),
        );
      }
    });
  });

  test('the neutral ramp climbs in order and shares one hue', () {
    for (final scheme in [dark, light]) {
      final ramp = [
        scheme.voidColor,
        scheme.background,
        scheme.surface,
      ].map((c) => c.computeLuminance()).toList();
      expect(ramp[0], lessThan(ramp[1]));
      expect(ramp[1], lessThan(ramp[2]));
    }
    // Neutrals are not grey: they all carry the same faint night-blue cast.
    for (final c in [dark.background, dark.surface, dark.border]) {
      expect(HSLColor.fromColor(c).saturation, greaterThan(0.05));
      expect(hueGap(c, dark.background), lessThan(30));
    }
  });
}
