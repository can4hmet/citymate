import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic color roles for CityMate, as a [ThemeExtension] so app code
/// reads `context.colors.background` etc. instead of Flutter's generic
/// [ColorScheme] — the spec's roles (elevatedSurface, brandPrimary,
/// premiumGold...) don't map cleanly onto Material's primary/secondary/
/// tertiary vocabulary.
///
/// The neutral ramp is ordered [voidColor] → [background] → [surface] →
/// [elevatedSurface], darkest first in dark mode. [voidColor] is the
/// product's signature: the nothing outside a city's boundary, where the
/// spec says the map is not dimmed but *absent*. [hairline] is a quieter
/// rule than [border], for legend dividers and grid ticks.
///
/// Light-mode rule for the brand tier. Measured against the light
/// background, [brandPrimary] is 3.01:1, [accent] 1.71:1 and [premiumGold]
/// 1.57:1 — all three fail as ink there, though they are fine as *fills*
/// carrying dark text. So in light mode the brand tier may only be a filled
/// background, never small text or a thin stroke; reach for [accentStrong]
/// when the accent has to behave like ink. Dark mode has no such
/// restriction (5.5:1 to 10.5:1 against the dark background).
///
/// [categories] and [transit] carry their own theme-appropriate values and
/// clear the 3:1 graphical threshold in both themes; see [AppColors] for
/// how the whole palette is derived.
@immutable
class AppColorScheme extends ThemeExtension<AppColorScheme> {
  const AppColorScheme({
    required this.voidColor,
    required this.background,
    required this.surface,
    required this.elevatedSurface,
    required this.hairline,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.brandPrimary,
    required this.accent,
    required this.accentStrong,
    required this.premiumGold,
    required this.categories,
    required this.transit,
  });

  factory AppColorScheme.dark() => const AppColorScheme(
    voidColor: AppColors.darkVoid,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    elevatedSurface: AppColors.darkElevatedSurface,
    hairline: AppColors.darkHairline,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    brandPrimary: AppColors.brandPrimary,
    accent: AppColors.accent,
    accentStrong: AppColors.accent,
    premiumGold: AppColors.premiumGold,
    categories: AppCategoryColors.dark(),
    transit: AppTransitColors.dark(),
  );

  factory AppColorScheme.light() => const AppColorScheme(
    voidColor: AppColors.lightVoid,
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    elevatedSurface: AppColors.lightElevatedSurface,
    hairline: AppColors.lightHairline,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    brandPrimary: AppColors.brandPrimary,
    accent: AppColors.accent,
    accentStrong: AppColors.accentStrongLight,
    premiumGold: AppColors.premiumGold,
    categories: AppCategoryColors.light(),
    transit: AppTransitColors.light(),
  );

  /// Outside the city boundary — deliberately not "dimmed map" but empty.
  final Color voidColor;
  final Color background;
  final Color surface;
  final Color elevatedSurface;

  /// A rule quieter than [border]: legend dividers, grid ticks, table rules.
  final Color hairline;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  /// De-emphasised data: ticks, coordinates, counts, captions.
  final Color textTertiary;
  final Color brandPrimary;
  final Color accent;

  /// [accent] adjusted until it is legible as ink on this theme's
  /// background — use for small labels and thin strokes. Identical to
  /// [accent] in dark mode, deepened in light mode.
  final Color accentStrong;
  final Color premiumGold;

  /// Pin colours, looked up by [BusinessCategory].
  final AppCategoryColors categories;

  /// Line colours, looked up by [TransitMode].
  final AppTransitColors transit;

  @override
  AppColorScheme copyWith({
    Color? voidColor,
    Color? background,
    Color? surface,
    Color? elevatedSurface,
    Color? hairline,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? brandPrimary,
    Color? accent,
    Color? accentStrong,
    Color? premiumGold,
    AppCategoryColors? categories,
    AppTransitColors? transit,
  }) {
    return AppColorScheme(
      voidColor: voidColor ?? this.voidColor,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      elevatedSurface: elevatedSurface ?? this.elevatedSurface,
      hairline: hairline ?? this.hairline,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      accent: accent ?? this.accent,
      accentStrong: accentStrong ?? this.accentStrong,
      premiumGold: premiumGold ?? this.premiumGold,
      categories: categories ?? this.categories,
      transit: transit ?? this.transit,
    );
  }

  @override
  AppColorScheme lerp(ThemeExtension<AppColorScheme>? other, double t) {
    if (other is! AppColorScheme) return this;
    return AppColorScheme(
      voidColor: Color.lerp(voidColor, other.voidColor, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      elevatedSurface: Color.lerp(elevatedSurface, other.elevatedSurface, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      premiumGold: Color.lerp(premiumGold, other.premiumGold, t)!,
      categories: categories.lerp(other.categories, t),
      transit: transit.lerp(other.transit, t),
    );
  }
}
