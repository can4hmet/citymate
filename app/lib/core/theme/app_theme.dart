import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Assembles [ThemeData] from [AppColorScheme] and [AppTypography], and
/// overrides every component theme Material would otherwise supply a
/// default for — so a raw Material widget dropped in by mistake still
/// cannot introduce a colour the system does not own (CLAUDE.md §1.2).
///
/// Both themes are built by the same function from the same roles. Nothing
/// is special-cased per brightness, because the palette already encodes the
/// inversion: `brand`/`onBrand` flip, and everything else follows.
abstract final class AppTheme {
  static ThemeData light({bool highContrast = false}) =>
      _build(AppColorScheme.light(), Brightness.light, highContrast);

  static ThemeData dark({bool highContrast = false}) =>
      _build(AppColorScheme.dark(), Brightness.dark, highContrast);

  static ThemeData _build(
    AppColorScheme baseColors,
    Brightness brightness,
    bool highContrast,
  ) {
    final colors = highContrast ? baseColors.enhanced(brightness) : baseColors;
    final outline = highContrast
        ? colors.border
        : colors.border.withValues(alpha: 0.6);
    final typography = AppTypography.standard();
    final isDark = brightness == Brightness.dark;

    ThemeData base(TextTheme text) => ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: colors.brand,
        contrastLevel: highContrast ? 1 : 0,
        brightness: brightness,
        surface: colors.surface,
        onSurface: colors.textPrimary,
        error: colors.error,
      ),
      extensions: [colors, typography],
      fontFamily: typography.body.fontFamily,
      textTheme: text,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.heading.copyWith(
          color: colors.textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.hairline,
        thickness: 1,
        space: 1,
      ),
      switchTheme: SwitchThemeData(
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) {
            return highContrast ? colors.accent : colors.brand;
          }
          return highContrast ? colors.surface : null;
        }),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) return null;
          if (states.contains(WidgetState.selected)) {
            return highContrast ? colors.surface : colors.onBrand;
          }
          return highContrast ? colors.textSecondary : null;
        }),
        trackOutlineColor: highContrast
            ? WidgetStatePropertyAll(colors.border)
            : null,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colors.surfaceMuted,
        selectedColor: colors.brand,
        disabledColor: colors.surfaceMuted,
        labelStyle: typography.label.copyWith(color: colors.textPrimary),
        secondaryLabelStyle: typography.label.copyWith(color: colors.onBrand),
        shape: const StadiumBorder(),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.half,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style:
            ElevatedButton.styleFrom(
              backgroundColor: colors.brand,
              foregroundColor: colors.onBrand,
              // Hollow, not muted-filled. The disabled state used to be
              // surfaceMuted — the same fill as a text field, at the same
              // radius and height — so on the sign-in screen the disabled
              // "Giriş yap" sat under two fields and read as a third one.
              // An outline keeps it recognisably a button while saying it
              // is not ready.
              disabledBackgroundColor: colors.background,
              disabledForegroundColor: colors.textTertiary,
              elevation: 0,
              textStyle: typography.body.weighted(FontWeight.w700),
              minimumSize: const Size(44, 52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.control),
              ),
            ).copyWith(
              side: WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.disabled)
                    ? BorderSide(color: colors.border, width: 1.5)
                    : BorderSide.none,
              ),
            ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.brand,
          foregroundColor: colors.onBrand,
          elevation: 0,
          minimumSize: const Size(44, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.textPrimary,
          side: BorderSide(color: colors.border),
          minimumSize: const Size(44, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.textPrimary,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        // Translucent, not the opaque surfaceMuted this used to be. Forms
        // now sit on a glass card over the mesh field, and an opaque slab
        // inside a translucent card reads as a control pasted in from a
        // different design — which is exactly how it looked on device. A
        // low-alpha fill lets the field recede into the same material as
        // the card while the hairline keeps its edge findable.
        fillColor: highContrast
            ? colors.surfaceMuted
            : isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.white.withValues(alpha: 0.55),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space2,
          vertical: AppSpacing.space2,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: outline),
        ),
        // Focus is shown by a ring in the text colour, not a colour change:
        // there is no accent hue to change to.
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(
            color: colors.textPrimary,
            width: highContrast ? 2.5 : 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: BorderSide(color: colors.error, width: 1.5),
        ),
        labelStyle: typography.body.copyWith(color: colors.textSecondary),
        hintStyle: typography.body.copyWith(color: colors.textTertiary),
        errorStyle: typography.bodySmall.copyWith(color: colors.error),
        helperStyle: typography.bodySmall.copyWith(
          color: colors.textTertiary,
        ),
        // Material clips both of these to one line by default, which in
        // Turkish means a sentence that fits comfortably in English gets
        // an ellipsis instead of a second line. Two is enough for every
        // string in the app and still bounded, so a field cannot grow
        // without limit at a large text scale.
        helperMaxLines: 2,
        errorMaxLines: 2,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
    );

    return base(
      TextTheme(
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
        labelSmall: typography.labelSmall.copyWith(color: colors.textTertiary),
      ),
    );
  }
}
