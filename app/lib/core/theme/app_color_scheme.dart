import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic colour roles for CityMate, as a [ThemeExtension] so widgets read
/// `context.colors.surface` rather than Flutter's generic [ColorScheme],
/// whose primary/secondary/tertiary vocabulary does not describe this
/// product.
///
/// **[brand] does not invert with the theme.** Everything else here does —
/// background, surface, text all flip between light and dark — but the
/// brand colour is read straight off the mark, and the mark does not
/// change when the system theme does. For the full three-stop gradient
/// version of this same colour (used on buttons, the auth header, the
/// splash frame) see `AppGradients`, in `design_system/tokens/` alongside
/// spacing and radii — it is a plain token, not theme data, for the same
/// reason those are.
///
/// Colour that survives is colour that carries information: [categories]
/// and [transit] for map data, and [premiumGold] / [error] / [success] for
/// exactly the three states they name.
@immutable
class AppColorScheme extends ThemeExtension<AppColorScheme> {
  const AppColorScheme({
    required this.voidColor,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.hairline,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.brand,
    required this.onBrand,
    required this.premiumGold,
    required this.error,
    required this.success,
    required this.categories,
    required this.transit,
    this.highContrast = false,
  });

  factory AppColorScheme.light() => const AppColorScheme(
    voidColor: AppColors.lightVoid,
    background: AppColors.lightBackground,
    surface: AppColors.lightSurface,
    surfaceMuted: AppColors.lightSurfaceMuted,
    hairline: AppColors.lightHairline,
    border: AppColors.lightBorder,
    textPrimary: AppColors.lightTextPrimary,
    textSecondary: AppColors.lightTextSecondary,
    textTertiary: AppColors.lightTextTertiary,
    accent: AppColors.brand,
    brand: AppColors.brand,
    onBrand: AppColors.onBrand,
    premiumGold: AppColors.premiumGoldLight,
    error: AppColors.errorLight,
    success: AppColors.successLight,
    categories: AppCategoryColors.light(),
    transit: AppTransitColors.light(),
  );

  factory AppColorScheme.dark() => const AppColorScheme(
    voidColor: AppColors.darkVoid,
    background: AppColors.darkBackground,
    surface: AppColors.darkSurface,
    surfaceMuted: AppColors.darkSurfaceMuted,
    hairline: AppColors.darkHairline,
    border: AppColors.darkBorder,
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textTertiary: AppColors.darkTextTertiary,
    accent: AppColors.darkAccent,
    brand: AppColors.brand,
    onBrand: AppColors.onBrand,
    premiumGold: AppColors.premiumGoldDark,
    error: AppColors.errorDark,
    success: AppColors.successDark,
    categories: AppCategoryColors.dark(),
    transit: AppTransitColors.dark(),
  );

  /// Effective contrast, including a device-local opt-in on platforms
  /// where Flutter cannot report the system setting.
  final bool highContrast;

  AppColorScheme enhanced(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return copyWith(
      highContrast: true,
      background: dark
          ? AppColors.contrastDarkBackground
          : AppColors.contrastLightBackground,
      surface: dark ? AppColors.contrastDarkSurface : AppColors.lightSurface,
      surfaceMuted: dark
          ? AppColors.contrastDarkMuted
          : AppColors.contrastLightMuted,
      hairline: dark
          ? AppColors.contrastDarkHairline
          : AppColors.contrastLightHairline,
      border: dark
          ? AppColors.contrastDarkBorder
          : AppColors.contrastLightBorder,
      textPrimary: dark ? AppColors.onBrand : AppColors.contrastLightPrimary,
      textSecondary: dark
          ? AppColors.contrastDarkSecondary
          : AppColors.contrastLightSecondary,
      textTertiary: dark
          ? AppColors.contrastDarkTertiary
          : AppColors.contrastLightTertiary,
      accent: dark ? AppColors.contrastDarkAccent : AppColors.contrastBlue,
      brand: AppColors.contrastBlue,
      premiumGold: dark
          ? AppColors.contrastDarkGold
          : AppColors.contrastLightGold,
      error: dark ? AppColors.contrastDarkError : AppColors.contrastLightError,
      success: dark
          ? AppColors.contrastDarkSuccess
          : AppColors.contrastLightSuccess,
    );
  }

  /// Outside the city boundary — deliberately not a dimmed map but empty.
  final Color voidColor;
  final Color background;

  /// Cards and sheets: white in light mode, a lifted navy in dark.
  final Color surface;

  /// The quiet fill behind icon buttons, chips and inert wells.
  final Color surfaceMuted;

  /// A rule quieter than [border]: list dividers, grid ticks.
  final Color hairline;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  /// De-emphasised data: units, counts, captions, tick labels.
  final Color textTertiary;

  /// Foreground blue for links, action glyphs and keyboard focus.
  /// Use [brand] for a filled control with white text.
  final Color accent;

  /// Flat brand fallback. Same value in both themes — see the class doc.
  final Color brand;

  /// Foreground for anything sitting on [brand].
  final Color onBrand;

  /// Marks a paid feature. Never used for emphasis.
  final Color premiumGold;
  final Color error;
  final Color success;

  /// Pin colours, looked up by [BusinessCategory]. Map data only.
  final AppCategoryColors categories;

  /// Line colours, looked up by [TransitMode]. Map data only.
  final AppTransitColors transit;

  @override
  AppColorScheme copyWith({
    bool? highContrast,
    Color? voidColor,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? hairline,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? brand,
    Color? onBrand,
    Color? premiumGold,
    Color? error,
    Color? success,
    AppCategoryColors? categories,
    AppTransitColors? transit,
  }) {
    return AppColorScheme(
      highContrast: highContrast ?? this.highContrast,
      voidColor: voidColor ?? this.voidColor,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      hairline: hairline ?? this.hairline,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accent: accent ?? this.accent,
      brand: brand ?? this.brand,
      onBrand: onBrand ?? this.onBrand,
      premiumGold: premiumGold ?? this.premiumGold,
      error: error ?? this.error,
      success: success ?? this.success,
      categories: categories ?? this.categories,
      transit: transit ?? this.transit,
    );
  }

  @override
  AppColorScheme lerp(ThemeExtension<AppColorScheme>? other, double t) {
    if (other is! AppColorScheme) return this;
    return AppColorScheme(
      highContrast: t < .5 ? highContrast : other.highContrast,
      voidColor: Color.lerp(voidColor, other.voidColor, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      brand: Color.lerp(brand, other.brand, t)!,
      onBrand: Color.lerp(onBrand, other.onBrand, t)!,
      premiumGold: Color.lerp(premiumGold, other.premiumGold, t)!,
      error: Color.lerp(error, other.error, t)!,
      success: Color.lerp(success, other.success, t)!,
      categories: categories.lerp(other.categories, t),
      transit: transit.lerp(other.transit, t),
    );
  }
}
