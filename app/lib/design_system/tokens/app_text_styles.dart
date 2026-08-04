import 'package:citymate/core/theme/app_color_scheme.dart' show AppColorScheme;
import 'package:citymate/core/theme/app_typography.dart' show AppTypography;
import 'package:flutter/painting.dart';

/// Font family names as registered in pubspec.yaml's `fonts:` section.
abstract final class AppFontFamily {
  const AppFontFamily._();
  static const String balooTwo = 'BalooTwo';
  static const String manrope = 'Manrope';
}

/// Raw [TextStyle] tokens per CLAUDE.md §10's four named roles. Colors are
/// intentionally omitted here — [AppTypography] (core/theme) is where these
/// combine with [AppColorScheme] roles for actual use via `context.typography`.
abstract final class AppTextStyles {
  const AppTextStyles._();
  // Display — Baloo 2 / 800, spec range 32–42.
  static const TextStyle display = TextStyle(
    fontFamily: AppFontFamily.balooTwo,
    fontWeight: FontWeight.w800,
    fontSize: 36,
    height: 1.2,
  );
  static const TextStyle displayLarge = TextStyle(
    fontFamily: AppFontFamily.balooTwo,
    fontWeight: FontWeight.w800,
    fontSize: 42,
    height: 1.15,
  );

  // Heading — Baloo 2 / 700, spec range 20–24.
  static const TextStyle heading = TextStyle(
    fontFamily: AppFontFamily.balooTwo,
    fontWeight: FontWeight.w700,
    fontSize: 22,
    height: 1.2,
  );
  static const TextStyle headingLarge = TextStyle(
    fontFamily: AppFontFamily.balooTwo,
    fontWeight: FontWeight.w700,
    fontSize: 24,
    height: 1.2,
  );

  // Body — Manrope / 500, spec range 14–16. Never below 14 (accessibility
  // floor from §1.6).
  static const TextStyle bodySmall = TextStyle(
    fontFamily: AppFontFamily.manrope,
    fontWeight: FontWeight.w500,
    fontSize: 14,
    height: 1.5,
  );
  static const TextStyle body = TextStyle(
    fontFamily: AppFontFamily.manrope,
    fontWeight: FontWeight.w500,
    fontSize: 15,
    height: 1.5,
  );
  static const TextStyle bodyLarge = TextStyle(
    fontFamily: AppFontFamily.manrope,
    fontWeight: FontWeight.w500,
    fontSize: 16,
    height: 1.5,
  );

  // Label — Manrope / 800, uppercase + letter-spacing, spec range 11–12.
  static const TextStyle labelSmall = TextStyle(
    fontFamily: AppFontFamily.manrope,
    fontWeight: FontWeight.w800,
    fontSize: 11,
    letterSpacing: 0.4,
    height: 1.3,
  );
  static const TextStyle label = TextStyle(
    fontFamily: AppFontFamily.manrope,
    fontWeight: FontWeight.w800,
    fontSize: 12,
    letterSpacing: 0.4,
    height: 1.3,
  );
}
