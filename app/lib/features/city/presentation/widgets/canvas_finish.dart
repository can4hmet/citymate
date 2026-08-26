import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:flutter/material.dart';

/// What the screen adds on top of the canvas: a vignette, two soft edges and
/// a grain.
///
/// **The frost is gone, and it was costing more than it bought.** Both bands
/// used to be real `BackdropFilter` blurs behind a `ShaderMask` — two
/// full-width blurs plus a `saveLayer`, repainted on every frame the country
/// moved. §10 allows glass where something genuinely floats over content,
/// and it also says a blur that nothing reads through is a GPU bill with no
/// picture attached: the dock below is an opaque pill and the rail above is
/// type on a fade, so neither needs the map behind it softened. On the
/// entry-level Android §1.9 names as the floor, that pair of filters was the
/// single most expensive thing on the screen.
///
/// What replaces them is what they were actually for: the sheet's own colour
/// gathering at the edges, so the country recedes under the chrome instead
/// of running into it.
class CanvasFinish extends StatelessWidget {
  const CanvasFinish({
    required this.ground,
    required this.topBand,
    required this.bottomBand,
    super.key,
  });

  /// The sheet's own colour, so the vignette deepens *it* rather than laying
  /// a grey wash over a light canvas.
  final Color ground;

  /// How far the fade reaches from each edge.
  final double topBand;
  final double bottomBand;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return IgnorePointer(
      child: RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  radius: 0.95,
                  colors: [
                    ground.withValues(alpha: 0),
                    // A lighter hand in the light theme: the same 50% that
                    // reads as depth on a night sheet reads as dirt on a
                    // pale one.
                    ground.withValues(alpha: isDark ? 0.46 : 0.28),
                  ],
                  stops: const [0.55, 1],
                ),
              ),
            ),
            _Edge(
              height: topBand,
              ground: ground,
              fromTop: true,
              strength: isDark ? 0.66 : 0.5,
            ),
            _Edge(
              height: bottomBand,
              ground: ground,
              fromTop: false,
              strength: isDark ? 0.66 : 0.5,
            ),
            GrainOverlay(opacity: isDark ? 0.035 : 0.02, seed: 33),
          ],
        ),
      ),
    );
  }
}

/// One band of the sheet's colour, gone by the time it leaves the edge.
class _Edge extends StatelessWidget {
  const _Edge({
    required this.height,
    required this.ground,
    required this.fromTop,
    required this.strength,
  });

  final double height;
  final Color ground;
  final bool fromTop;
  final double strength;

  @override
  Widget build(BuildContext context) {
    if (height <= 0) return const SizedBox.shrink();

    return Positioned(
      top: fromTop ? 0 : null,
      bottom: fromTop ? null : 0,
      left: 0,
      right: 0,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: fromTop ? Alignment.topCenter : Alignment.bottomCenter,
            end: fromTop ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [
              ground.withValues(alpha: strength),
              ground.withValues(alpha: 0),
            ],
            // Held for the first third, then a long tail: a straight fade
            // leaves a visible band where it starts.
            stops: const [0.32, 1],
          ),
        ),
      ),
    );
  }
}
