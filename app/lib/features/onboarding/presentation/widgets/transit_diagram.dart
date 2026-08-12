import 'dart:async';

import 'package:citymate/core/theme/app_palette_families.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The transit slide, drawn as a line diagram rather than as a map.
///
/// **The three slides were the same picture three times.** Each one took
/// the same crop of the city plan and stacked a different layer on it, so
/// the flow read as one screen with its contents changing rather than as
/// three things worth looking at. This slide is the one that has an
/// obvious alternative form: every transit network in the world publishes
/// itself as a schematic, not as a map, because a schematic answers the
/// only question a rider has — which line, how many stops, where do I
/// change.
///
/// So the composition is a strip, not a plane: three coloured lines
/// running up the page, stops as beads on them, an interchange where two
/// meet. It shares nothing with the slide before it except the typeface.
///
/// **The drawing is the animation.** The lines extend upward as if being
/// traced, each stop pops when the line reaches it, and the labels slide
/// in behind. Nothing loops: the diagram finishes and holds, because a
/// network that keeps redrawing itself is a loading spinner.
class TransitDiagram extends StatefulWidget {
  const TransitDiagram({required this.active, super.key});

  /// Whether this is the slide being looked at. A PageView builds all of
  /// its children up front, so without this the diagram would draw itself
  /// while two screens away and be finished by the time anyone arrived.
  final bool active;

  @override
  State<TransitDiagram> createState() => _TransitDiagramState();
}

class _TransitDiagramState extends State<TransitDiagram>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void didUpdateWidget(TransitDiagram old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (!widget.active) {
      _draw.reset();
    } else if (context.reducedMotion) {
      _draw.value = 1;
    } else {
      unawaited(_draw.forward());
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!widget.active || _draw.isAnimating || _draw.value > 0) return;
    if (context.reducedMotion) {
      _draw.value = 1;
    } else {
      unawaited(_draw.forward());
    }
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // The diagram is drawn on the page ground, not on daylight map
    // artwork, so it takes the transit palette of the current theme.
    final lines = Theme.of(context).brightness == Brightness.dark
        ? const AppTransitColors.dark()
        : const AppTransitColors.light();

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _draw,
        builder: (context, _) => CustomPaint(
          painter: _DiagramPainter(
            t: _draw.value,
            lines: [lines.metro, lines.tram, lines.bus],
            stopFill: colors.surface,
            label: colors.textPrimary,
            muted: colors.textSecondary,
            hairline: colors.hairline,
            labelStyle: AppTextStyles.bodySmall,
            badgeStyle: AppTextStyles.labelSmall,
          ),
          // Takes the space it is given rather than measuring it: a
          // LayoutBuilder here handed the painter an unbounded height
          // whenever the page was laid out inside a scroll view, and a
          // painter given infinity draws nothing and takes the viewport
          // down with it.
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// One stop on the diagram.
typedef _Stop = (String name, bool interchange);

class _DiagramPainter extends CustomPainter {
  const _DiagramPainter({
    required this.t,
    required this.lines,
    required this.stopFill,
    required this.label,
    required this.muted,
    required this.hairline,
    required this.labelStyle,
    required this.badgeStyle,
  });

  final double t;
  final List<Color> lines;
  final Color stopFill;
  final Color label;
  final Color muted;
  final Color hairline;
  final TextStyle labelStyle;
  final TextStyle badgeStyle;

  /// Real stop names from the pilot city, in the order a rider meets them.
  /// Placeholder names would make this a picture of a diagram; these make
  /// it a diagram.
  static const _stops = <_Stop>[
    ('Kadıköy', false),
    ('Ayrılık Çeşmesi', true),
    ('Acıbadem', false),
    ('Ünalan', true),
    ('Göztepe', false),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // The spine runs up the left third; labels get the rest. A centred
    // line would leave two narrow gutters and no room for names.
    final x = size.width * 0.22;
    final top = size.height * 0.10;
    final bottom = size.height * 0.92;
    final span = bottom - top;
    final gap = span / (_stops.length - 1);

    // Drawn upward: the diagram builds toward where you are going.
    final drawn = Curves.easeInOutCubic.transform(_slice(t, 0, 0.62));
    final head = bottom - span * drawn;

    // The branch that leaves at the first interchange, so the drawing is
    // a network rather than a single line.
    final branchStart = bottom - gap;
    final branchDrawn = Curves.easeOutCubic.transform(_slice(t, 0.34, 0.78));
    if (branchDrawn > 0) {
      final path = Path()
        ..moveTo(x, branchStart)
        ..cubicTo(
          x + size.width * 0.10,
          branchStart - gap * 0.35,
          x + size.width * 0.16,
          branchStart - gap * 0.65,
          x + size.width * 0.18,
          branchStart - gap * 1.05,
        );
      _strokeUpTo(canvas, path, branchDrawn, lines[1], 5);
      // The branch ends on a stop, not in mid-air. A line that simply
      // stops reads as an unfinished drawing.
      if (branchDrawn > 0.98) {
        final end = Offset(x + size.width * 0.18, branchStart - gap * 1.05);
        canvas
          ..drawCircle(end, 7, Paint()..color = stopFill)
          ..drawCircle(
            end,
            7,
            Paint()
              ..color = lines[1]
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
      }
    }

    // The main spine.
    _strokeUpTo(
      canvas,
      Path()
        ..moveTo(x, bottom)
        ..lineTo(x, top),
      drawn,
      lines[0],
      7,
    );

    for (final (index, (name, interchange)) in _stops.indexed) {
      final y = bottom - gap * index;
      // Skips the stops the line has not reached yet. Stops are laid out
      // from the bottom up, so "not reached" means *above* the head, not
      // below it; the comparison was the wrong way round and only the
      // last stop ever drew.
      if (y < head - 2) continue;

      // Each stop lands as the line passes it, with the label a beat
      // behind — the order the eye wants: dot first, then its name.
      final arrival = _slice(drawn, index / _stops.length, 1);
      final pop = Curves.easeOutBack.transform(_slice(arrival, 0, 0.5));
      final radius = (interchange ? 11.0 : 8.0) * pop;
      if (radius <= 0) continue;

      canvas
        ..drawCircle(Offset(x, y), radius, Paint()..color = stopFill)
        ..drawCircle(
          Offset(x, y),
          radius,
          Paint()
            ..color = interchange ? lines[1] : lines[0]
            ..style = PaintingStyle.stroke
            ..strokeWidth = interchange ? 4 : 3,
        );

      final slide = Curves.easeOutCubic.transform(_slice(arrival, 0.2, 0.75));
      if (slide <= 0) continue;

      _text(
        canvas,
        name,
        Offset(x + 26 - 14 * (1 - slide), y - 10),
        labelStyle.copyWith(color: label.withValues(alpha: slide)),
        size.width - x - 40,
      );

      if (interchange) {
        _text(
          canvas,
          'AKTARMA',
          Offset(x + 26 - 14 * (1 - slide), y + 8),
          badgeStyle.copyWith(color: muted.withValues(alpha: slide * 0.9)),
          size.width - x - 40,
        );
      }
    }

    // A hairline where the network continues past the frame, so the strip
    // reads as a section of a line rather than as a line with two ends.
    if (drawn > 0.98) {
      canvas.drawLine(
        Offset(x, top),
        Offset(x, top - 18),
        Paint()
          ..color = hairline
          ..strokeWidth = 2,
      );
    }
  }

  void _strokeUpTo(
    Canvas canvas,
    Path path,
    double fraction,
    Color colour,
    double width,
  ) {
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * fraction),
      Paint()
        ..color = colour
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round,
    );
  }

  void _text(
    Canvas canvas,
    String value,
    Offset at,
    TextStyle style,
    double maxWidth,
  ) {
    (TextPainter(
      text: TextSpan(text: value, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth)).paint(canvas, at);
  }

  static double _slice(double v, double start, double end) =>
      ((v - start) / (end - start)).clamp(0.0, 1.0);

  @override
  bool shouldRepaint(_DiagramPainter old) => old.t != t || old.lines != lines;
}
