import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light and dark use identical type metrics across all roles', () {
    final light = AppTheme.light();
    final dark = AppTheme.dark();

    List<TextStyle> styles(ThemeData theme) {
      final type = theme.extension<AppTypography>()!;
      final text = theme.textTheme;
      return [
        type.display,
        type.displayLarge,
        type.heading,
        type.headingLarge,
        type.bodySmall,
        type.body,
        type.bodyLarge,
        type.labelSmall,
        type.label,
        text.displayLarge!,
        text.displayMedium!,
        text.displaySmall!,
        text.headlineLarge!,
        text.headlineMedium!,
        text.headlineSmall!,
        text.titleLarge!,
        text.titleMedium!,
        text.titleSmall!,
        text.bodyLarge!,
        text.bodyMedium!,
        text.bodySmall!,
        text.labelLarge!,
        text.labelMedium!,
        text.labelSmall!,
      ];
    }

    final reference = styles(dark);
    for (final (index, style) in styles(light).indexed) {
      final expected = reference[index];
      expect(style.fontFamily, expected.fontFamily);
      expect(style.fontWeight, expected.fontWeight);
      expect(style.fontVariations, expected.fontVariations);
      expect(style.fontSize, expected.fontSize);
      expect(style.height, expected.height);
      expect(style.letterSpacing, expected.letterSpacing);
    }
  });

  group('AppTheme.dark', () {
    final theme = AppTheme.dark();

    test('uses Material 3 and dark brightness', () {
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.dark);
    });

    test('scaffold background matches the spec dark background token', () {
      expect(theme.scaffoldBackgroundColor, AppColors.darkBackground);
    });

    test('carries the AppColorScheme and AppTypography extensions', () {
      final colors = theme.extension<AppColorScheme>();
      final typography = theme.extension<AppTypography>();

      expect(colors, isNotNull);
      expect(colors!.background, AppColors.darkBackground);
      expect(typography, isNotNull);
    });

    test('never falls back to Material default blue for buttons', () {
      final buttonStyle = theme.elevatedButtonTheme.style;
      final resolvedBackground = buttonStyle?.backgroundColor?.resolve({});

      expect(resolvedBackground, isNotNull);
      expect(resolvedBackground, isNot(Colors.blue));
      expect(resolvedBackground, AppColors.brand);
    });
  });

  group('AppTheme.light', () {
    final theme = AppTheme.light();

    test('uses Material 3 and light brightness', () {
      expect(theme.useMaterial3, isTrue);
      expect(theme.brightness, Brightness.light);
    });

    test('scaffold background matches the spec light background token', () {
      expect(theme.scaffoldBackgroundColor, AppColors.lightBackground);
    });
  });
}
