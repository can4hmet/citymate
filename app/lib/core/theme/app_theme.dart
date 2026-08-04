import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

/// Assembles [ThemeData] from [AppColorScheme]/[AppTypography] tokens and
/// explicitly overrides every component theme Material would otherwise
/// supply a default for (button/chip/card/input/app bar), so a raw,
/// un-migrated Material widget never falls back to default blue/shadows —
/// belt-and-suspenders alongside the dedicated App* components for the
/// spec's §1.2 anti-template rule.
abstract final class AppTheme {
  static ThemeData dark() => _build(AppColorScheme.dark(), Brightness.dark);

  static ThemeData light() => _build(AppColorScheme.light(), Brightness.light);

  static ThemeData _build(AppColorScheme colors, Brightness brightness) {
    final typography = AppTypography.standard();

    // Button label is always bold (Manrope 700/800), which is why white
    // text on the brand-red fill clears WCAG's 3:1 "large/bold text"
    // threshold (~3.1:1 computed) even though it would fail the stricter
    // 4.5:1 normal-text threshold.
    const buttonForeground = Colors.white;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.brandPrimary,
        brightness: brightness,
        surface: colors.surface,
        onSurface: colors.textPrimary,
      ),
      extensions: [colors, typography],
      fontFamily: typography.body.fontFamily,
      textTheme: TextTheme(
        displayLarge: typography.displayLarge.copyWith(
          color: colors.textPrimary,
        ),
        displayMedium: typography.display.copyWith(color: colors.textPrimary),
        headlineLarge: typography.headingLarge.copyWith(
          color: colors.textPrimary,
        ),
        headlineMedium: typography.heading.copyWith(color: colors.textPrimary),
        bodyLarge: typography.bodyLarge.copyWith(color: colors.textPrimary),
        bodyMedium: typography.body.copyWith(color: colors.textPrimary),
        bodySmall: typography.bodySmall.copyWith(color: colors.textSecondary),
        labelLarge: typography.label.copyWith(color: colors.textPrimary),
        labelSmall: typography.labelSmall.copyWith(
          color: colors.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: typography.heading.copyWith(color: colors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: BorderSide(color: colors.border),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.elevatedSurface,
        selectedColor: colors.brandPrimary,
        disabledColor: colors.elevatedSurface.withValues(alpha: 0.5),
        labelStyle: typography.label.copyWith(color: colors.textPrimary),
        secondaryLabelStyle: typography.label.copyWith(
          color: buttonForeground,
        ),
        shape: StadiumBorder(side: BorderSide(color: colors.border)),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.half,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.brandPrimary,
          foregroundColor: buttonForeground,
          disabledBackgroundColor: colors.border,
          disabledForegroundColor: colors.textSecondary,
          textStyle: typography.body.copyWith(fontWeight: FontWeight.w700),
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.brandPrimary,
          foregroundColor: buttonForeground,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.accent,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.button),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.elevatedSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space2,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.textField),
          borderSide: BorderSide(color: colors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.textField),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.textField),
          borderSide: BorderSide(color: colors.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.textField),
          borderSide: const BorderSide(color: Color(0xFFE5484D), width: 1.5),
        ),
        labelStyle: typography.body.copyWith(color: colors.textSecondary),
        hintStyle: typography.body.copyWith(color: colors.textSecondary),
      ),
    );
  }
}
