import 'dart:async';

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// An even ring in the brand's light blue, with one bright point travelling
/// around it.
///
/// **Painted, not decorated, and that is the whole reason this widget
/// exists.** [Border] inside a [BoxDecoration] was the obvious way to draw
/// these rings and it produced visibly uneven ones: a fractional width lands
/// between device pixels, and because a box border is built as four
/// sub-paths rather than one stroked outline, the top and bottom edges
/// resolve their coverage differently. On a 2.75× screen the result reads as
/// a hand-drawn rectangle — thicker along the bottom, thinner across the
/// top. One stroked path at a single width has no seams to disagree about.
///
/// The travelling light is measured along that same path with
/// `PathMetrics` — once, into a table of points — so it follows the corners
/// exactly instead of being approximated by a rotating sweep gradient.
///
/// **A beam, not a dot.** The first version drew a bright core with a glow
/// around it and it read as a bead sliding along a wire — a hard object on
/// the ring rather than light in it, and loud enough to pull the eye off the
/// form. What is here now has no endpoints at all: the segment is stroked in
/// pieces whose opacity rises and falls across its length, so it fades up
/// out of the ring and back down into it. Flutter cannot run a gradient
/// along a curved path, and this is what it has instead.
///
/// Endless by design; §1.5 wants a lit edge to stay lit rather than run once
/// and stop. Stilled by reduced motion and by [AmbientMotion.debugStill].
///
/// **It had to be made cheap before it could be left running.** The first
/// version rebuilt the ring's `PathMetrics` and called `extractPath`
/// eighteen times on every frame — which is fine on a phone and not fine on
/// a software rasteriser, where two of these on one screen measured at
/// three quarters of a CPU with nobody touching anything. The path is now
/// sampled once per size into a table of points, and a frame is eighteen
/// short lines looked up out of it. Same ring, same beam, none of the
/// per-frame geometry.
class BrandRing extends StatefulWidget {
  const BrandRing({
    required this.child,
    super.key,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.width = 1.2,
    this.enabled = true,
    this.glow = false,
    this.dwell,
    this.wake,
  });

  final Widget child;

  /// Ignored when [shape] is a circle.
  final BorderRadius? borderRadius;

  final BoxShape shape;
  final double width;

  /// On a large card, give the travelling light a soft halo like the auth
  /// panel. Compact controls keep their fine, single-line beam.
  final bool glow;

  /// A disabled control keeps the ring and loses the beam: the edge still
  /// says "this is a control", the movement no longer says "press me".
  final bool enabled;

  /// How long the beam travels before parking. Null keeps it going.
  ///
  /// **Endless is right on a screen you pass through and wrong on one you
  /// sit on.** The auth flow is four fields and a button; the picker is a
  /// map somebody reads. A light lapping a control forever behind that map
  /// is §1.5's "runs forever" case, and it is not free: two of these at
  /// sixty frames a second measured at four fifths of a CPU on the
  /// entry-level hardware §1.9 names as the floor, with nobody touching
  /// anything.
  ///
  /// Given a dwell, the beam runs its laps, comes round to the same
  /// off-centre spot the reduce-motion path parks at, and stops there. The
  /// edge stays lit; the screen stops producing frames.
  ///
  /// Measured on the entry-level hardware §1.9 names as the floor: a beam
  /// running costs two thirds of a core, a beam parked costs nothing. That
  /// is a real bill for a decoration and a fair one for a signal, which is
  /// what [wake] is for.
  final Duration? dwell;

  /// Notifies when the screen is being used, and the beam starts again.
  ///
  /// **A dwell alone makes the light look broken.** Seven seconds after
  /// arrival it parks, and everything after that — every tap, every drag,
  /// every return to the screen — happens next to a control that has
  /// visibly given up. Woken on use, the edge is alive whenever anyone is
  /// there to see it and still when nobody is, which is what §1.5 means by
  /// motion that carries meaning rather than motion that runs.
  final Listenable? wake;

  @override
  State<BrandRing> createState() => _BrandRingState();
}

class _BrandRingState extends State<BrandRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Slow. A point that laps a 38px pill quickly is a loading indicator;
    // one this slow is a highlight that happens to move.
    duration: const Duration(milliseconds: 4200),
  );

  /// The sampled ring, kept across frames. See [_RingTable].
  final _RingCache _cache = _RingCache();

  /// Where a parked beam sits: across the top edge, off-centre, so a still
  /// ring still looks lit rather than merely outlined.
  static const double _parked = 0.32;

  bool _started = false;
  bool _parking = false;
  bool _beam = true;
  Timer? _clock;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (context.reducedMotion || AmbientMotion.debugStill) {
      // Parked a third of the way round: across the top edge, off-centre, so
      // a still ring still looks lit rather than merely outlined.
      _controller.value = _parked;
      _beam = false;
      return;
    }
    unawaited(_controller.repeat());

    if (widget.dwell == null) return;
    _controller.addListener(_maybePark);
    widget.wake?.addListener(_wake);
    _restartClock();
  }

  void _restartClock() {
    final dwell = widget.dwell;
    if (dwell == null) return;
    _clock?.cancel();
    _clock = Timer(dwell, () {
      if (mounted) _parking = true;
    });
  }

  /// Somebody touched the screen. Light it again.
  void _wake() {
    if (!mounted || widget.dwell == null) return;
    if (context.reducedMotion || AmbientMotion.debugStill) return;
    _parking = false;
    _restartClock();
    if (_beam && _controller.isAnimating) return;
    if (!_beam) setState(() => _beam = true);
    _controller.addListener(_maybePark);
    unawaited(_controller.repeat());
  }

  /// Stops on the next pass through the parking spot, and puts the beam
  /// away with it.
  ///
  /// **A stopped beam is not a still beam, it is no beam.** The first
  /// version parked it lit, on the reasoning that a still ring should still
  /// look lit — and what that actually produced was a quarter of the ring
  /// drawn half again as thick as the rest and frozen there, which reads
  /// exactly like a ring somebody drew by hand. An even edge is what a
  /// frame is.
  void _maybePark() {
    if (!_parking) return;
    if ((_controller.value - _parked).abs() > 0.015) return;
    _controller
      ..removeListener(_maybePark)
      ..stop()
      ..value = _parked;
    _parking = false;
    if (mounted) setState(() => _beam = false);
  }

  @override
  void didUpdateWidget(BrandRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.wake == widget.wake) return;
    oldWidget.wake?.removeListener(_wake);
    widget.wake?.addListener(_wake);
  }

  @override
  void dispose() {
    _clock?.cancel();
    widget.wake?.removeListener(_wake);
    _controller
      ..removeListener(_maybePark)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) => CustomPaint(
          foregroundPainter: _RingPainter(
            progress: _controller.value,
            width: widget.width,
            glow: widget.glow,
            radius: widget.borderRadius,
            isCircle: widget.shape == BoxShape.circle,
            showBeam: widget.enabled && _beam,
            enabled: widget.enabled,
            isDark: isDark,
            cache: _cache,
          ),
          child: child,
        ),
        child: widget.child,
      ),
    );
  }
}

/// The ring, sampled once: where it goes and how far along each sample is.
///
/// Sampling rather than measuring per frame is the whole optimisation. At
/// these sizes the spacing between samples is about a pixel, so a straight
/// line between two of them is the arc.
class _RingTable {
  _RingTable(this.path, this.points, this.total);

  factory _RingTable.of(Path path) {
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return _RingTable(path, const [], 0);
    final metric = metrics.first;
    final total = metric.length;
    if (total <= 0) return _RingTable(path, const [], 0);

    // One sample per pixel or so, and never fewer than enough to round a
    // corner.
    final count = total.ceil().clamp(48, 400);
    final points = <Offset>[
      for (var i = 0; i < count; i++)
        metric.getTangentForOffset(total * i / count)?.position ?? Offset.zero,
    ];
    return _RingTable(path, points, total);
  }

  final Path path;
  final List<Offset> points;
  final double total;

  bool get isEmpty => points.isEmpty;

  /// Where the ring is, [distance] along it. Wraps.
  Offset at(double distance) {
    final n = points.length;
    var t = (distance % total) / total * n;
    if (t < 0) t += n;
    final i = t.floor() % n;
    final f = t - t.floor();
    final a = points[i];
    final b = points[(i + 1) % n];
    return Offset(a.dx + (b.dx - a.dx) * f, a.dy + (b.dy - a.dy) * f);
  }
}

/// Holds the sampled ring for one widget, across rebuilds.
class _RingCache {
  _RingTable? table;
  Object? key;
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.width,
    required this.radius,
    required this.isCircle,
    required this.showBeam,
    required this.glow,
    required this.enabled,
    required this.isDark,
    required this.cache,
  });

  final double progress;
  final double width;
  final BorderRadius? radius;
  final bool isCircle;
  final bool showBeam;
  final bool glow;
  final bool enabled;
  final bool isDark;
  final _RingCache cache;

  /// The brand's light blue at the strength each theme needs.
  ///
  /// [AppColors.gradientTop] is the top stop of the gradient every primary
  /// surface in the product carries, so it is *the* bright blue rather than a
  /// new accent. On a pale card it is too light to read as an edge, so light
  /// mode takes the middle stop — the same colour a step down the same
  /// sweep.
  Color get _edge => isDark ? AppColors.gradientTop : AppColors.gradientMid;

  _RingTable _table(Size size) {
    final key = Object.hash(size, width, radius, isCircle);
    final existing = cache.table;
    if (existing != null && cache.key == key) return existing;

    final bounds = (Offset.zero & size).deflate(width / 2);
    final rrect = isCircle
        ? RRect.fromRectAndRadius(bounds, Radius.circular(bounds.shortestSide))
        : (radius ?? BorderRadius.circular(999)).toRRect(bounds);
    final table = _RingTable.of(Path()..addRRect(rrect));
    cache
      ..table = table
      ..key = key;
    return table;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final table = _table(size);

    canvas.drawPath(
      table.path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        // Only a *disabled* control dims its edge. A parked one keeps
        // it: the ring is the control's outline, not the animation's
        // leftovers.
        ..color = _edge.withValues(
          alpha: !enabled
              ? .32
              : glow
              ? .58
              : .8,
        ),
    );

    if (!showBeam || table.isEmpty) return;

    final length = table.total;
    final head = length * progress;
    if (glow) {
      _paintGlow(canvas, size, table, head);
      return;
    }
    // A fraction of the perimeter rather than a fixed length, so the beam
    // reads the same on a 42px circle and a 160px pill.
    final beamLength = length * 0.26;

    // Enough pieces that the ramp between them is below a pixel at these
    // sizes, few enough to stay one cheap pass. Butt caps: a round cap on an
    // interior piece is a bulge, and bulges are what made the first version
    // look like a bead.
    // More pieces than before and barely wider than the ring: at 1.4×
    // the beam reads as the edge getting fatter, which is the one thing it
    // must not do.
    const pieces = 28;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width * 1.12
      ..strokeCap = StrokeCap.butt;

    for (var i = 0; i < pieces; i++) {
      final from = i / pieces;
      final to = (i + 1) / pieces;

      // Brightest around four fifths along, so the beam leans forward: most
      // of it trails the leading edge, which is what makes a moving light
      // read as moving rather than as a symmetric smear.
      final t = (from + to) / 2;
      final fade = t < 0.8 ? t / 0.8 : (1 - t) / 0.2;
      final alpha = _peak * Curves.easeInOut.transform(fade.clamp(0.0, 1.0));
      if (alpha <= 0.01) continue;

      canvas.drawLine(
        table.at(head - beamLength * (1 - from)),
        table.at(head - beamLength * (1 - to)),
        paint..color = _edge.withValues(alpha: alpha),
      );
    }
  }

  // A short section of the same outline carries the halo and its brighter
  // core. Limit the blur to this part of the edge, even on a wide card.
  void _paintGlow(Canvas canvas, Size size, _RingTable table, double head) {
    final bounds = Rect.fromCircle(
      center: table.at(head),
      radius: (size.shortestSide * .82).clamp(0.0, 80.0),
    );
    final shader = RadialGradient(
      colors: [
        if (isDark)
          Color.lerp(AppColors.gradientTop, AppColors.onBrand, .72)!
        else
          AppColors.gradientBottom,
        _edge,
        AppColors.gradientMid.withValues(alpha: 0),
      ],
      stops: const [0, .38, 1],
    ).createShader(bounds);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..shader = shader;
    canvas
      ..save()
      ..clipRect(bounds.inflate(12))
      ..drawPath(
        table.path,
        paint
          ..strokeWidth = width * 4
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      )
      ..drawPath(
        table.path,
        paint
          ..maskFilter = null
          ..strokeWidth = width * 1.55,
      )
      ..restore();
  }

  /// How bright the beam gets at its brightest.
  ///
  /// It sat under half on the reasoning that these rings are on the two
  /// smallest controls on the screen and what is behind them is what the
  /// person came for. True, and it was still too quiet to read as a moving
  /// light on a map this dark — the point of the beam is that it is seen.
  static const double _peak = 0.62;

  @override
  bool shouldRepaint(_RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.width != width ||
      oldDelegate.radius != radius ||
      oldDelegate.isCircle != isCircle ||
      oldDelegate.showBeam != showBeam ||
      oldDelegate.glow != glow ||
      oldDelegate.enabled != enabled ||
      oldDelegate.isDark != isDark;
}
