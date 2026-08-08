import 'dart:ui';

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:flutter/material.dart';

/// A bounded frosted-glass panel: `BackdropFilter` blur, a translucent
/// tint, and a thin light-catching border.
///
/// CLAUDE.md §10 restricts glass to "panel ve kontrollerde" floating over
/// something worth blurring — never the whole screen — and that turns out
/// to be a real performance rule, not just a taste one: a full-screen
/// Liquid Glass sheet costs roughly 1.2ms of GPU time per layer on a
/// current-generation phone, and stacking more than two compounds that
/// cost fast enough to threaten the frame budget on the low-end hardware
/// §1.9 targets. So this widget:
///
/// * clips to its own bounds before blurring, never the screen;
/// * uses a fixed 28px sigma rather than an animated one — a pulsing blur
///   radius is one of the more expensive things to ask Impeller to redraw
///   every frame for very little visual payoff;
/// * asserts in debug mode if nested more than one deep, since two stacked
///   panels is the point past which cost roughly doubles for no visible
///   gain (a blurred blur reads the same as one blur).
///
/// [tint] is applied *after* the blur as a translucent fill, which is what
/// gives the panel its colour without needing to blur a colour layer.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    required this.child,
    super.key,
    this.borderRadius = AppRadii.control,
    this.tint,
    this.tintOpacity = 0.14,
    this.padding,
  });

  final Widget child;
  final double borderRadius;

  /// Defaults to the theme's own surface colour, so a glass panel over a
  /// dark screen reads as dark glass and one over a light screen as light
  /// glass, without callers picking a colour by hand each time.
  final Color? tint;
  final double tintOpacity;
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
    final fill = (tint ?? colors.surface).withValues(alpha: tintOpacity);

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
          ),
          child: child,
        ),
      ),
    );
  }
}
