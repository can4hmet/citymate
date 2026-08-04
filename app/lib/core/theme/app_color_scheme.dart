import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic color roles for CityMate, as a [ThemeExtension] so app code
/// reads `context.colors.background` etc. instead of Flutter's generic
/// [ColorScheme] — the spec's roles (elevatedSurface, brandPrimary,
/// premiumGold...) don't map cleanly onto Material's primary/secondary/
/// tertiary vocabulary.
///
/// Light-mode contrast rule (computed against the spec's given hex values):
/// [brandPrimary] (~3.1:1), [accent] (~1.7:1) and [premiumGold] (~1.6:1) all
/// fail WCAG body-text contrast as thin text/icon strokes on light
/// surfaces, but reach ~9-9.4:1 when used as a *filled background* under
/// lightTextPrimary-colored foreground text. Consuming components must
/// therefore only use these three as fill colors (chip/badge/button
/// backgrounds, pin/icon fills ≥24px) in light mode, never as small text or
/// thin icon strokes directly on the light background/surface. Dark mode
/// has no such restriction (11:1+ against near-black surfaces).
@immutable
class AppColorScheme extends ThemeExtension<AppColorScheme> {
  const AppColorScheme({
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.brandPrimary,
    required this.accent,
    required this.premiumGold,
  });

  factory AppColorScheme.dark() => const AppColorScheme(
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    elevatedSurface: AppColors.darkElevatedSurface,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    brandPrimary: AppColors.brandPrimary,
    accent: AppColors.accent,
    premiumGold: AppColors.premiumGold,
  );

  /// No distinct "elevated surface" row exists in the spec's light-mode
  /// table — light-mode elevation relies on shadow, not a color shift, so
  /// [elevatedSurface] matches [surface] here.
  factory AppColorScheme.light() => const AppColorScheme(
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    elevatedSurface: AppColors.lightSurface,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    brandPrimary: AppColors.brandPrimary,
    accent: AppColors.accent,
    premiumGold: AppColors.premiumGold,
  );

  final Color background;
  final Color surface;
  final Color elevatedSurface;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color brandPrimary;
  final Color accent;
  final Color premiumGold;

  @override
  AppColorScheme copyWith({
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? brandPrimary,
    Color? accent,
    Color? premiumGold,
  }) {
    return AppColorScheme(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      accent: accent ?? this.accent,
      premiumGold: premiumGold ?? this.premiumGold,
    );
  }

  @override
  AppColorScheme lerp(ThemeExtension<AppColorScheme>? other, double t) {
    if (other is! AppColorScheme) return this;
    return AppColorScheme(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      premiumGold: Color.lerp(premiumGold, other.premiumGold, t)!,
    );
  }
}
