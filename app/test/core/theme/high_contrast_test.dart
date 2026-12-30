import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double ratio(Color a, Color b) {
  final x = a.computeLuminance() + .05;
  final y = b.computeLuminance() + .05;
  return x > y ? x / y : y / x;
}

void main() {
  for (final dark in [false, true]) {
    test('small text on standard surfaces remains readable, dark $dark', () {
      final colors = dark ? AppColorScheme.dark() : AppColorScheme.light();
      for (final ground in [
        colors.background,
        colors.surface,
        colors.surfaceMuted,
      ]) {
        for (final text in [
          colors.textPrimary,
          colors.textSecondary,
          colors.textTertiary,
        ]) {
          expect(ratio(text, ground), greaterThanOrEqualTo(4.5));
        }
      }
    });
    test('high contrast text, buttons, controls, and focus, dark $dark', () {
      final theme = dark
          ? AppTheme.dark(highContrast: true)
          : AppTheme.light(highContrast: true);
      final colors = theme.extension<AppColorScheme>()!;
      expect(colors.highContrast, isTrue);
      expect(ratio(colors.onBrand, colors.brand), greaterThanOrEqualTo(7));
      for (final ground in [
        colors.background,
        colors.surface,
        colors.surfaceMuted,
      ]) {
        for (final text in [
          colors.textPrimary,
          colors.textSecondary,
          colors.textTertiary,
          colors.accent,
          colors.error,
          colors.success,
          colors.premiumGold,
        ]) {
          expect(
            ratio(text, ground),
            greaterThanOrEqualTo(7),
            reason: '$text on $ground',
          );
        }
        for (final edge in [colors.border, colors.hairline]) {
          expect(ratio(edge, ground), greaterThanOrEqualTo(3));
        }
      }
      final inputs = theme.inputDecorationTheme;
      expect(inputs.fillColor, colors.surfaceMuted);
      for (final edge in [
        inputs.enabledBorder!,
        inputs.focusedBorder!,
        inputs.errorBorder!,
      ]) {
        expect(
          ratio(edge.borderSide.color, inputs.fillColor!),
          greaterThanOrEqualTo(3),
        );
      }
      expect(
        inputs.focusedBorder!.borderSide.width,
        greaterThan(inputs.enabledBorder!.borderSide.width),
      );
    });
  }
}
