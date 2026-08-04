import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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
      expect(resolvedBackground, AppColors.brandPrimary);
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
