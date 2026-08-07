import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// Semantic colour roles for CityMate, as a [ThemeExtension] so widgets read
/// `context.colors.surface` rather than Flutter's generic [ColorScheme],
/// whose primary/secondary/tertiary vocabulary does not describe this
/// product.
///
/// **There is no accent role.** The interface is one navy hue at varying
/// lightness, and [brand] is that same navy — so nothing in the chrome is
/// coloured. Anything that needs to stand out does so through weight,
/// contrast and space, not hue.
///
/// [brand] and [onBrand] are an inverting pair: in light mode [brand] is
/// deep navy carrying white, in dark mode it is a pale panel carrying navy.
/// That single pair drives every emphasis block, primary button and active
/// navigation state in both themes.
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
    required this.brand,
    required this.onBrand,
    required this.premiumGold,
    required this.error,
    required this.success,
    required this.categories,
    required this.transit,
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
    brand: AppColors.lightBrand,
    onBrand: AppColors.lightOnBrand,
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
    brand: AppColors.darkBrand,
    onBrand: AppColors.darkOnBrand,
    premiumGold: AppColors.premiumGoldDark,
    error: AppColors.errorDark,
    success: AppColors.successDark,
    categories: AppCategoryColors.dark(),
    transit: AppTransitColors.dark(),
  );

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

  /// The single emphasis colour. Dark navy in light mode, pale in dark.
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
    Color? voidColor,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? hairline,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? brand,
    Color? onBrand,
    Color? premiumGold,
    Color? error,
    Color? success,
    AppCategoryColors? categories,
    AppTransitColors? transit,
  }) {
    return AppColorScheme(
      voidColor: voidColor ?? this.voidColor,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      hairline: hairline ?? this.hairline,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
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
      voidColor: Color.lerp(voidColor, other.voidColor, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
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
