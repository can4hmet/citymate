import 'dart:ui';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:flutter/material.dart';

/// A frosted panel that lets the map show through it.
///
/// Glass earns its place in exactly one situation in CityMate: a control
/// or panel floating *over the map*, where blurring what is behind it keeps
/// the user's sense of place while still making the panel readable. It is
/// not decoration to be sprinkled on cards that sit on a flat background —
/// with nothing behind it, a blur costs GPU time and buys nothing.
///
/// Blur is expensive and the cost scales with both the blurred area and the
/// sigma, which matters because §1.9 requires 60fps on entry-level Android.
/// This widget therefore:
///
/// * keeps [_sigma] in the low teens rather than the 20s;
/// * never animates the sigma, which would re-run the filter every frame;
/// * wraps itself in a [RepaintBoundary] so a scrolling neighbour does not
///   drag the filter into its repaints;
/// * exposes [frosted], so a caller on weak hardware — or one that simply
///   has nothing behind the panel — can fall back to an opaque surface
///   with no [BackdropFilter] at all.
///
/// The tint is deliberately not pure white-on-transparent: it is the
/// theme's own elevated surface at partial opacity, so the panel still
/// belongs to the palette instead of washing the map grey.
class AppGlassSurface extends StatelessWidget {
  const AppGlassSurface({
    required this.child,
    super.key,
    this.frosted = true,
    this.borderRadius,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;

  /// Whether to actually blur. Off means an opaque surface and no filter.
  final bool frosted;
  final BorderRadiusGeometry? borderRadius;
  final EdgeInsetsGeometry padding;

  static const double _sigma = 14;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final radius = borderRadius ?? BorderRadius.circular(AppRadii.card);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // A dark panel needs to stay dark to keep text legible over a bright
    // map; a light one needs the opposite. Opacity is high enough that the
    // panel reads as a surface, low enough that the map still shows.
    final blur = frosted && !colors.highContrast;
    final tint = colors.surfaceMuted.withValues(
      alpha: blur ? (isDark ? 0.72 : 0.78) : 1,
    );

    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: tint,
        borderRadius: radius is BorderRadius ? radius : null,
        border: Border.all(
          // The lit edge that makes glass read as glass rather than as a
          // translucent rectangle.
          color: colors.highContrast
              ? colors.border
              : colors.textPrimary.withValues(alpha: isDark ? 0.10 : 0.06),
        ),
      ),
      child: Padding(padding: padding, child: child),
    );

    if (!frosted) {
      return ClipRRect(borderRadius: radius, child: content);
    }

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          // Keep fields and scroll positions mounted during a system change.
          enabled: blur,
          filter: ImageFilter.blur(sigmaX: _sigma, sigmaY: _sigma),
          child: content,
        ),
      ),
    );
  }
}
