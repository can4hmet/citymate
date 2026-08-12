import 'dart:ui';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:flutter/material.dart';

/// A bounded frosted-glass panel: `BackdropFilter` blur, a translucent
/// tint, a light-catching rim and an inner highlight.
///
/// CLAUDE.md §10 restricts glass to panels and controls floating over
/// something worth blurring, never the whole screen, and that is a
/// performance rule as much as a taste one: a full-screen frosted sheet
/// costs roughly 1.2ms of GPU time per layer on a current phone, and
/// stacking more than two compounds fast enough to threaten the frame
/// budget on the low-end hardware §1.9 targets. So this widget:
///
/// * clips to its own bounds before blurring, never the screen;
/// * uses a fixed 28px sigma rather than an animated one — a pulsing blur
///   radius is one of the more expensive things to ask Impeller to redraw
///   every frame for very little visual payoff;
/// * asserts in debug mode if nested more than one deep, since two stacked
///   panels is the point past which cost roughly doubles for no visible
///   gain (a blurred blur reads the same as one blur).
///
/// **Blur alone does not make glass.** What sells a pane as a physical
/// object is its edge: a hairline rim that catches light, and a brighter
/// inner line along the top where the edge would refract. Without those,
/// a `BackdropFilter` reads as a smudge. Both are here, and both flip
/// direction with the theme.
///
/// **The opacity is not symmetric between themes, and cannot be.** White
/// at 14% over a dark screen is a clearly readable panel; white at 14%
/// over a light screen is nothing at all — the panel disappears and its
/// contents lose their contrast against the page. So the default is
/// derived from the theme: heavy in light, lighter in dark.
///
/// Under [MediaQueryData.highContrast] the blur is dropped and the fill
/// goes opaque. A translucent panel is exactly what that setting exists to
/// opt out of.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    super.key,
    this.borderRadius = AppRadii.control,
    this.tint,
    this.tintOpacity,
    this.padding,
  });

  final Widget child;
  final double borderRadius;

  /// Defaults to the theme's own surface colour, so a glass panel over a
  /// dark screen reads as dark glass and one over a light screen as light
  /// glass, without callers picking a colour by hand each time.
  final Color? tint;

  /// Null means "whatever this theme needs to stay readable" — which is
  /// the right answer nearly everywhere. Pass a number only to make a
  /// panel deliberately more transparent than readable-by-default.
  final double? tintOpacity;

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    assert(
      context.findAncestorWidgetOfExactType<GlassSurface>() == null,
      'GlassSurface nested inside another GlassSurface — flatten to one '
      'layer. A second backdrop blur roughly doubles the GPU cost of this '
      'panel for a result indistinguishable from a single blur.',
    );

    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final opaque = MediaQuery.highContrastOf(context);

    // **Not white.** Filling the pane with the surface colour at high
    // alpha made it a white card that happened to have a blur behind it —
    // the flattest possible reading of glass, and the one everybody ships.
    // Real frosted glass is grey-blue, because it is scattering the light
    // behind it rather than replacing it, and it is never one flat value:
    // it is brighter where the light enters and darker where the pane
    // curves away. So the fill is a *gradient*, and its light tint is the
    // page's own cool grey rather than white.
    final base = tint ?? (isDark ? colors.surface : colors.surfaceMuted);
    final alpha = tintOpacity ?? (isDark ? 0.32 : 0.52);
    final fill = base.withValues(alpha: alpha);
    final fillBright = Color.lerp(
      base,
      Colors.white,
      isDark ? 0.10 : 0.55,
    )!.withValues(alpha: alpha + (isDark ? 0.06 : 0.12));

    final pane = DecoratedBox(
      decoration: BoxDecoration(
        gradient: opaque
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [fillBright, fill, fill],
                stops: const [0, 0.55, 1],
              ),
        color: opaque ? base : null,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.16)
              : Colors.white.withValues(alpha: 0.62),
        ),
        boxShadow: [
          // Tinted to the brand's blue-black rather than neutral: a grey
          // shadow on a saturated ground reads as dirt.
          BoxShadow(
            color: const Color(
              0xFF0A1B3D,
            ).withValues(alpha: isDark ? 0.4 : 0.16),
            blurRadius: 40,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Stack(
        children: [
          // The refracted top edge. One hairline, brightest at the top and
          // gone a few pixels down — this is the detail that separates a
          // pane of glass from a blurred rectangle.
          Positioned(
            top: 0,
            left: borderRadius,
            right: borderRadius,
            height: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0),
                    Colors.white.withValues(alpha: isDark ? 0.34 : 0.95),
                    Colors.white.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ],
      ),
    );

    if (opaque) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: pane,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: pane,
      ),
    );
  }
}
