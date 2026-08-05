import 'package:flutter/material.dart';

/// Picks a WCAG-safe icon/text color for a solid-filled [background] —
/// black87 on light fills, white on dark/saturated fills. Exists because
/// several of CityMate's accent colors (turquoise, gold) are themselves
/// light, so an accent-colored glyph on a light tint of that same accent
/// (as used for category badges) can fail contrast in light mode; a solid
/// fill with a computed foreground sidesteps that regardless of theme.
Color accessibleForegroundFor(Color background) {
  return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
      ? Colors.white
      : Colors.black87;
}
