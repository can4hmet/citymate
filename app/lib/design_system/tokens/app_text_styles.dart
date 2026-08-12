import 'package:citymate/core/theme/app_color_scheme.dart' show AppColorScheme;
import 'package:citymate/core/theme/app_typography.dart' show AppTypography;
import 'package:flutter/painting.dart';

/// Font family names as registered in pubspec.yaml's `fonts:` section.
abstract final class AppFontFamily {
  const AppFontFamily._();
  static const String balooTwo = 'BalooTwo';
  static const String manrope = 'Manrope';
  static const String caveat = 'Caveat';
}

/// Raw [TextStyle] tokens per CLAUDE.md §10's four named roles. Colors are
/// intentionally omitted here — [AppTypography] (core/theme) is where these
/// combine with [AppColorScheme] roles for actual use via `context.typography`.
///
/// **Every style sets `fontVariations` as well as `fontWeight`, and both
/// must agree.** Both families ship as single variable files with one
/// `wght` axis. `fontWeight` alone only chooses which *registered face* to
/// use, and there is only one face per family here, so it selected that
/// file and then rendered it at the axis default — 400 for Baloo 2 and 200
/// for Manrope. The entire app was drawn in Regular and ExtraLight no
/// matter what any style asked for: display, heading, body and label all
/// arrived at the same visual weight, which is §1.2's "text written in a
/// single font weight with no hierarchy" arriving by accident rather than
/// by choice.
///
/// `fontVariations` is what actually moves the axis. `fontWeight` stays
/// alongside it so the pubspec face match still resolves exactly and no
/// synthetic emboldening is layered on top. `_wght` keeps the pair in
/// sync — it is the only way to set a weight in this file.
///
/// Guarded by `typography_weight_test.dart`.
abstract final class AppTextStyles {
  const AppTextStyles._();

  /// One weight, expressed both ways, so they cannot drift apart.
  static List<FontVariation> _wght(FontWeight weight) => [
    FontVariation('wght', (weight.index + 1) * 100),
  ];

  static TextStyle _style({
    required String family,
    required FontWeight weight,
    required double size,
    required double height,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: family,
    fontWeight: weight,
    fontVariations: _wght(weight),
    fontSize: size,
    height: height,
    letterSpacing: letterSpacing,
  );

  // Display — Baloo 2 / 800, spec range 32–42.
  static final TextStyle display = _style(
    family: AppFontFamily.balooTwo,
    weight: FontWeight.w800,
    size: 36,
    height: 1.2,
  );
  static final TextStyle displayLarge = _style(
    family: AppFontFamily.balooTwo,
    weight: FontWeight.w800,
    size: 42,
    height: 1.15,
  );

  // Heading — Baloo 2 / 700, spec range 20–24.
  static final TextStyle heading = _style(
    family: AppFontFamily.balooTwo,
    weight: FontWeight.w700,
    size: 22,
    height: 1.2,
  );
  static final TextStyle headingLarge = _style(
    family: AppFontFamily.balooTwo,
    weight: FontWeight.w700,
    size: 24,
    height: 1.2,
  );

  // Body — Manrope / 500, spec range 14–16. Never below 14 (accessibility
  // floor from §1.6).
  static final TextStyle bodySmall = _style(
    family: AppFontFamily.manrope,
    weight: FontWeight.w500,
    size: 14,
    height: 1.5,
  );
  static final TextStyle body = _style(
    family: AppFontFamily.manrope,
    weight: FontWeight.w500,
    size: 15,
    height: 1.5,
  );
  static final TextStyle bodyLarge = _style(
    family: AppFontFamily.manrope,
    weight: FontWeight.w500,
    size: 16,
    height: 1.5,
  );

  /// A handwritten aside, and only that.
  ///
  /// **One use, deliberately.** A script face applied to headings, or
  /// dropped into the middle of one to emphasise a word, is the move that
  /// makes a product look like a greetings card — and mixing families
  /// inside a single headline is amateur regardless of which families.
  /// What handwriting is genuinely good for is a different *voice*: a note
  /// in the margin, written by a person rather than by the interface. So
  /// it appears where the app is saying something reassuring in its own
  /// words, never as a label and never inside a heading.
  static final TextStyle script = _style(
    family: AppFontFamily.caveat,
    weight: FontWeight.w600,
    size: 19,
    height: 1.25,
  );

  /// Public form of the pairing, for the handful of places that need a
  /// weight the tokens do not name.
  static List<FontVariation> variationsFor(FontWeight weight) => _wght(weight);

  // Label — Manrope / 800, uppercase + letter-spacing, spec range 11–12.
  static final TextStyle labelSmall = _style(
    family: AppFontFamily.manrope,
    weight: FontWeight.w800,
    size: 11,
    height: 1.3,
    letterSpacing: 0.4,
  );
  static final TextStyle label = _style(
    family: AppFontFamily.manrope,
    weight: FontWeight.w800,
    size: 12,
    height: 1.3,
    letterSpacing: 0.4,
  );
}

extension AppTextStyleWeight on TextStyle {
  /// Re-weights a token.
  ///
  /// Use this instead of `copyWith(fontWeight: ...)`, which on a variable
  /// font changes only the face lookup and leaves the axis — and therefore
  /// the rendered weight — exactly where it was. Every `fontWeight`
  /// override in the app goes through here; `typography_weight_test.dart`
  /// fails if one does not.
  TextStyle weighted(FontWeight weight) => copyWith(
    fontWeight: weight,
    fontVariations: AppTextStyles.variationsFor(weight),
  );
}
