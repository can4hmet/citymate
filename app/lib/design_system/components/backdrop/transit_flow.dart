import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:flutter/material.dart';

/// A band of transit lines, flowing.
///
/// This is CityMate's own graphic language rather than a borrowed one. Every
/// onboarding screen in the world can put a purple gradient behind a white
/// card; a moving transit network belongs to an app that actually draws
/// transit networks. The five colours are the ones §10 already assigns to
/// metro, tram, bus, minibus and ferry — nothing decorative is invented, the
/// band is coloured because the product's data is coloured.
///
/// Deliberately **not** the city-island silhouette. That idea belongs to the
/// city screen, where the boundary means something specific; repeating it
/// behind every form would wear it out and say the wrong thing on screens
/// that have nothing to do with a map.
///
/// The lines are abstract: they run off both edges and do not describe any
/// real route. They are a texture, not a diagram, so nobody can misread them
/// as information.
class TransitFlow extends StatefulWidget {
  const TransitFlow({
    super.key,
    this.height = 210,
    this.seed = 3,
  });

  final double height;

  /// Fixes which arrangement is drawn, so a screen keeps the same band
  /// across rebuilds instead of reshuffling.
  final int seed;

  @override
  State<TransitFlow> createState() => _TransitFlowState();
}

class _TransitFlowState extends State<TransitFlow>
    with TickerProviderStateMixin {
  /// Draws the lines on, once, when the screen opens.
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  /// Carries the dashes along the lines after they are drawn.
  ///
  /// One long pass, not a repeat. A permanently looping background paints a
  /// frame every 16ms for as long as the screen is open, which §1.9 counts
  /// as work the app should not be doing while the user is just reading a
  /// form — and on a low-end phone it is the kind of constant cost that
  /// shows up as heat rather than as jank. So the band moves while the user
  /// is arriving and settles once they are here.
  late final AnimationController _flow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
      // §1.5: reduced motion gets the finished picture, not a slower one.
      _reveal.value = 1;
    } else {
      unawaited(_reveal.forward());
      unawaited(_flow.forward());
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      // The band repaints every frame while the flow runs; the boundary
      // keeps that off the rest of the screen's layer (§1.9).
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_reveal, _flow]),
          builder: (context, _) => CustomPaint(
            painter: _TransitFlowPainter(
              reveal: Curves.easeOutCubic.transform(_reveal.value),
              phase: _flow.value,
              seed: widget.seed,
              onBrand: Theme.of(context).brightness == Brightness.dark,
            ),
            size: Size.infinite,
          ),
        ),
      ),
    );
  }
}

class _TransitFlowPainter extends CustomPainter {
  _TransitFlowPainter({
    required this.reveal,
    required this.phase,
    required this.seed,
    required this.onBrand,
  });

  final double reveal;
  final double phase;
  final int seed;

  /// The band always sits on the brand block, which is dark in the light
  /// theme and light in the dark one. The transit palette has a variant for
  /// each, and picking the wrong one is the difference between lines you
  /// can see and lines you cannot.
  final bool onBrand;

  static const List<TransitMode> _modes = [
    TransitMode.metro,
    TransitMode.tram,
    TransitMode.bus,
    TransitMode.minibus,
    TransitMode.sea,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // On the light theme the brand block is navy, so the lines need the
    // dark-theme (lighter) variants to read against it, and vice versa.
    final colors = onBrand
        ? const AppTransitColors.light()
        : const AppTransitColors.dark();
    final random = math.Random(seed);

    for (var i = 0; i < _modes.length; i++) {
      // Each line enters slightly after the one before, so the network
      // assembles instead of appearing all at once.
      final start = i * 0.10;
      final progress = ((reveal - start) / 0.6).clamp(0.0, 1.0);
      if (progress <= 0) continue;

      final path = _routeFor(size, random, i);
      final paint = Paint()
        ..color = colors.of(_modes[i]).withValues(alpha: 0.9)
        ..strokeWidth = i == 0 ? 3 : 2.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      for (final metric in path.computeMetrics()) {
        final drawn = metric.extractPath(0, metric.length * progress);
        // Alternating direction keeps the band from reading as one sheet
        // sliding sideways. Eased so the motion arrives at a stop rather
        // than being cut off mid-travel when the pass ends.
        final eased = Curves.easeOutSine.transform(phase);
        final travel = eased * size.width * 0.9 * (i.isEven ? 1 : -1);
        canvas.drawPath(
          _dash(drawn, dash: 18, gap: 14, phase: travel),
          paint,
        );
      }
    }
  }

  Path _routeFor(Size size, math.Random random, int index) {
    // Lines run past both edges: a route that starts and stops inside the
    // frame looks like a diagram of something, and this is texture.
    //
    // Confined to the top 60% of the band: the bottom holds the back
    // control and, on the resting screen, the wordmark. A line drawn
    // straight through the letters of "CityMate" is not texture, it is a
    // legibility bug — this is what happened the first time.
    final y = size.height * (0.06 + index * 0.115);
    final sway = size.height * (0.03 + random.nextDouble() * 0.045);

    final knots = <Offset>[
      Offset(-size.width * 0.1, y + sway),
      Offset(size.width * 0.22, y - sway),
      Offset(size.width * 0.52, y + sway * 0.6),
      Offset(size.width * 0.78, y - sway * 0.8),
      Offset(size.width * 1.1, y + sway * 0.3),
    ];

    final path = Path()..moveTo(knots.first.dx, knots.first.dy);
    for (var i = 0; i < knots.length - 1; i++) {
      final p0 = i == 0 ? knots[i] : knots[i - 1];
      final p1 = knots[i];
      final p2 = knots[i + 1];
      final p3 = i + 2 < knots.length ? knots[i + 2] : p2;
      path.cubicTo(
        p1.dx + (p2.dx - p0.dx) / 6,
        p1.dy + (p2.dy - p0.dy) / 6,
        p2.dx - (p3.dx - p1.dx) / 6,
        p2.dy - (p3.dy - p1.dy) / 6,
        p2.dx,
        p2.dy,
      );
    }
    return path;
  }

  /// Turns a path into dashes, offset by [phase] so the pattern travels.
  ///
  /// Written here rather than added as a dependency: it is a dozen lines,
  /// and §1.4 asks licence, maintenance and size questions of every package
  /// before it goes in. Not worth it for this.
  Path _dash(
    Path source, {
    required double dash,
    required double gap,
    required double phase,
  }) {
    final result = Path();
    final period = dash + gap;
    for (final metric in source.computeMetrics()) {
      var distance = (phase % period) - period;
      while (distance < metric.length) {
        final end = distance + dash;
        if (end > 0) {
          result.addPath(
            metric.extractPath(
              math.max(distance, 0),
              math.min(end, metric.length),
            ),
            Offset.zero,
          );
        }
        distance += period;
      }
    }
    return result;
  }

  @override
  bool shouldRepaint(_TransitFlowPainter old) =>
      old.reveal != reveal ||
      old.phase != phase ||
      old.seed != seed ||
      old.onBrand != onBrand;
}
