import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/painting.dart';

/// The one signature gradient, in the handful of directions it actually
/// gets used in.
///
/// Deliberately a single named sweep, not a palette of gradients — the
/// point of a signature is that it repeats. It appears on primary buttons,
/// the auth header, the splash mark and nowhere decorative; every other
/// surface in the product stays flat. A different gradient on every screen
/// would be the "renk kalabalığı" (colour clutter) CLAUDE.md explicitly
/// warns against, just spread across three stops instead of one.
abstract final class AppGradients {
  const AppGradients._();

  static const List<Color> _stops = [
    AppColors.gradientTop,
    AppColors.gradientMid,
    AppColors.gradientBottom,
  ];

  /// Top-to-bottom: crown of the mark down to its point. The default
  /// orientation — headers, the splash frame.
  static const LinearGradient vertical = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: _stops,
  );

  /// Corner-to-corner, for compact controls (buttons, chips) where a purely
  /// vertical sweep across a 52px-tall control barely reads as a gradient
  /// at all.
  /// The same three stops laid left to right.
  ///
  /// For an edge rather than a surface: a hairline along the top of a
  /// control, where a vertical sweep would have nowhere to travel. The one
  /// place the brand appears on the picker, which is why it is a line and
  /// not a fill — §10 allows exactly one gradient on a screen.
  static const LinearGradient horizontal = LinearGradient(colors: _stops);

  static const LinearGradient diagonal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: _stops,
  );

  // Brand shading is shared by both themes, independent of the page palette.
  static const Color _buttonShade = Color(0xFF030711);

  /// Same diagonal sweep behind white action labels. Shade the two
  /// brighter stops once so the text clears 4.5:1 even over the grain,
  /// without painting a second overlay on each button.
  static final LinearGradient primaryButton = LinearGradient(
    begin: diagonal.begin,
    end: diagonal.end,
    colors: [
      Color.lerp(AppColors.gradientTop, _buttonShade, .35)!,
      Color.lerp(AppColors.gradientMid, _buttonShade, .21)!,
      AppColors.gradientBottom,
    ],
  );

  /// Centred glow for the splash mark's beacon-pulse and pressed/glow
  /// states — radiates the same three stops outward instead of across.
  static const RadialGradient glow = RadialGradient(
    colors: _stops,
    radius: 0.9,
  );
}
