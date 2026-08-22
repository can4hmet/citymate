import 'dart:async';

import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_gradients.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// Which fragment of the network the band draws.
///
/// The band is the same object on every auth screen, but not the same
/// picture: an earlier version of this flow was rejected precisely because
/// it put "the same blue block on every screen". The scene is the part that
/// changes, and each one says something true about the screen it is on.
enum AuthBandScene {
  /// Three lines running in and meeting one pin. Sign-in: routes that
  /// already exist, arriving somewhere known.
  arrival,

  /// Two settled lines and a third being laid down beside them. Sign-up:
  /// something is being added to the network.
  newRoute,

  /// Two calm parallels. Everything in between — a code, a reset, a phone
  /// number — where the screen is a step on the way rather than a door.
  waypoint,
}

/// The brand plate every auth screen opens with.
///
/// §10 describes this surface and the app had drifted off it. What was here
/// instead was a full-screen drifting colour mesh with a glass panel
/// floating in the middle: five pastel blobs that belong to no product in
/// particular, under a pane of glass with nothing behind it worth
/// refracting. Three rules were being broken at once — colour used as
/// decoration rather than data, glass used where nothing floats over
/// content, and every block on the screen centred.
///
/// What §10 actually asks for is here: the brand gradient in the **top
/// band** of the sign-in and sign-up screens, and on it "ulaşım hatlarının
/// akan bandı" — the product's own transit lines, drawing themselves once
/// and then resting. The lines are not ornament. They are the thing this
/// app draws, drawn at the door.
///
/// **The band gets out of the way when someone types.** With a keyboard up,
/// a 190px header is 190px of picture standing between a person and the
/// field they are filling in, and it is the single reason this flow used to
/// scroll. Focus anything and the band folds to a 60px rail carrying the
/// back button and the title; blur and it comes back. That is §4's camera
/// move — the one that flies from the country map down into a city —
/// applied to a form, and it is what buys the room to fit one screen.
class AuthHeaderBand extends StatelessWidget {
  const AuthHeaderBand({
    required this.scene,
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.compact,
    super.key,
    this.trailing,
  });

  final AuthBandScene scene;
  final String title;
  final String subtitle;
  final VoidCallback onBack;

  /// True while the keyboard is open. Drives the fold.
  final bool compact;

  /// An escape hatch in the top-right corner — "Misafir" on sign-in. Up
  /// here rather than under the submit button, where a second full-width
  /// control would compete with the one action the screen is asking for.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final reduced = context.reducedMotion;

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: _BandBackdrop(scene: scene, compact: compact),
          ),
          AnimatedSize(
            duration: reduced
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: SafeArea(
              bottom: false,
              child: compact
                  ? _CompactContent(
                      title: title,
                      onBack: onBack,
                      trailing: trailing,
                    )
                  : _FullContent(
                      title: title,
                      subtitle: subtitle,
                      onBack: onBack,
                      trailing: trailing,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The gradient, the grain, the lines and the scrim, in that order.
class _BandBackdrop extends StatelessWidget {
  const _BandBackdrop({required this.scene, required this.compact});

  final AuthBandScene scene;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        // Folded, the band is only 60px tall, and the full sweep compressed
        // into 60px puts its lightest stop — L 0.72 — directly behind white
        // text at 2.3:1. The bottom two stops both clear 4.5:1 under white,
        // so the fold reads as the sweep's own deep end sliding up rather
        // than as a different colour.
        gradient: compact
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppColors.gradientMid, AppColors.gradientBottom],
              )
            : AppGradients.vertical,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // §10 asks for it by name: a flat 200px gradient with nothing on
          // it reads as a CSS swatch rather than as a printed surface.
          const GrainOverlay(),
          if (!compact) TransitRibbon(scene: scene),
          // Bottom-weighted, and it is doing contrast work rather than
          // mood: the title sits in the band's lower third, and this is
          // what keeps white on it above 4.5:1 even at the mid stop.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x00081B4A), Color(0x33081B4A)],
                stops: [0.45, 1],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FullContent extends StatelessWidget {
  const _FullContent({
    required this.title,
    required this.subtitle,
    required this.onBack,
    required this.trailing,
  });

  final String title;
  final String subtitle;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.space1,
        AppSpacing.space2,
        // Clears the sheet, which is pulled up over the band's last 28px.
        AppSpacing.space5 + AppSpacing.space1,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // **Two controls and a wide gap, and the gap is the point.** A
          // wordmark sat between them until it was seen on a device: the
          // transit lines sweep across exactly this height, and they ran
          // straight through the letters of "CityMate". Moving the lines
          // was not the fix — there is nowhere else on a band this size for
          // them to go — and dimming them until they stopped colliding
          // would have left the signature invisible.
          //
          // The wordmark went instead, because it was the one element here
          // carrying no information: the app's name is on the launcher
          // icon, the splash, and the screen the user came from, and the
          // title two lines below is what they are actually reading. What
          // is left on the row is a back button and a way out, far enough
          // apart that the lines pass between them.
          Row(
            children: [
              _BandBackButton(onBack: onBack),
              const Spacer(),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.space1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  // Left, not centred. §1.2 rules out layouts where
                  // everything is centred, and a heading over a form has a
                  // left edge to share with the fields under it.
                  //
                  // Line caps here and below are a ceiling on the band's
                  // own height: the band is a fixed-size child of the page
                  // Column, so text that grows without limit — a long
                  // title at an enlarged scale — would push the form off
                  // the bottom of the screen rather than shrink it.
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.display.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: AppSpacing.half + 2),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The folded state: one row, and everything on it still works.
///
/// The back button in particular. A header that collapses to nothing the
/// moment a field takes focus leaves a person with a keyboard up and no
/// visible way out of the screen.
class _CompactContent extends StatelessWidget {
  const _CompactContent({
    required this.title,
    required this.onBack,
    required this.trailing,
  });

  final String title;
  final VoidCallback onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space1,
        AppSpacing.half,
        AppSpacing.space2,
        AppSpacing.space4,
      ),
      child: Row(
        children: [
          _BandBackButton(onBack: onBack),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.heading.copyWith(
                color: Colors.white,
                fontSize: 18,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Plain, not glass.
///
/// There is nothing behind this button to refract — it sits on a flat
/// gradient — and §10 costs a glass panel at roughly 1.2ms of GPU for that
/// nothing. White ink on a deep blue is both cheaper and more legible.
class _BandBackButton extends StatelessWidget {
  const _BandBackButton({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onBack,
      icon: const Icon(AppIcons.back),
      color: Colors.white,
      tooltip: 'Geri',
      style: IconButton.styleFrom(
        highlightColor: Colors.white.withValues(alpha: 0.16),
      ),
    );
  }
}

/// A text action sized for the band's top-right corner.
class BandTextAction extends StatelessWidget {
  const BandTextAction({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space2),
        minimumSize: const Size(44, 44),
        shape: const StadiumBorder(),
        backgroundColor: Colors.white.withValues(alpha: 0.14),
        textStyle: AppTextStyles.bodySmall.weighted(FontWeight.w700),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          if (icon != null) ...[
            const SizedBox(width: AppSpacing.half + 2),
            Icon(icon, size: 15),
          ],
        ],
      ),
    );
  }
}

/// The lines, drawing themselves once.
///
/// Kept to the band's upper half on purpose: below that is where the title
/// and the subtitle live, and a line running behind a word is the thing
/// that made the onboarding station labels unreadable before they were
/// moved onto their own plates. Up here the ribbon has the space to itself.
///
/// One finite pass, not `repeat()` — §1.9 does not count frames painted at
/// rest as free. It draws over 1.5 seconds, holds, and stops.
class TransitRibbon extends StatefulWidget {
  const TransitRibbon({required this.scene, super.key});

  final AuthBandScene scene;

  @override
  State<TransitRibbon> createState() => _TransitRibbonState();
}

class _TransitRibbonState extends State<TransitRibbon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    if (MediaQuery.disableAnimationsOf(context)) {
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
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _draw,
        builder: (context, _) => CustomPaint(
          painter: _RibbonPainter(
            scene: widget.scene,
            progress: Curves.easeOutCubic.transform(_draw.value),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

/// One route: its colour, the band of height it occupies, and how much it
/// bends on the way across.
class _Route {
  const _Route({
    required this.color,
    required this.entry,
    required this.exit,
    required this.bend,
    required this.stops,
    this.delay = 0,
  });

  final Color color;

  /// Where it crosses the left and right edges, as a fraction of the band's
  /// height.
  final double entry;
  final double exit;

  /// How far it swings away from a straight line between the two, again as
  /// a fraction of height. Signed.
  final double bend;

  /// Positions of the station dots along the route, 0–1.
  final List<double> stops;

  /// Fraction of the whole draw to wait before this one starts, so the
  /// three lines arrive one after another rather than as one gesture.
  final double delay;
}

// **Cool hues only, and that is a constraint the ground imposes.** The map
// palette has a khaki for buses and a terracotta for minibuses; over a
// saturated blue both go muddy — the khaki in particular reads as a dirty
// smear rather than as a route. The three that survive contact with this
// background are the ones already near it on the wheel: metro's cyan,
// tram's violet and the sea line's green. Buses keep their colour where it
// carries meaning, which is the map.
const _arrival = <_Route>[
  _Route(
    color: AppColors.transitMetro,
    entry: 0.16,
    exit: 0.62,
    bend: 0.10,
    stops: [0.22, 0.58, 0.86],
  ),
  _Route(
    color: AppColors.transitTram,
    entry: 0.72,
    exit: 0.34,
    bend: -0.14,
    stops: [0.34, 0.74],
    delay: 0.16,
  ),
  _Route(
    color: AppColors.transitSea,
    entry: 0.44,
    exit: 0.90,
    bend: 0.18,
    stops: [0.48],
    delay: 0.32,
  ),
];

const _newRoute = <_Route>[
  _Route(
    color: AppColors.transitMetro,
    entry: 0.28,
    exit: 0.26,
    bend: -0.12,
    stops: [0.30, 0.70],
  ),
  _Route(
    color: AppColors.transitSea,
    entry: 0.78,
    exit: 0.70,
    bend: 0.10,
    stops: [0.24, 0.62, 0.88],
    delay: 0.14,
  ),
  // The one being laid down: it starts late and it is the only route
  // carrying a stop right at its own end, which is where the new thing is.
  _Route(
    color: AppColors.transitTram,
    entry: 0.52,
    exit: 0.46,
    bend: 0.26,
    stops: [0.44, 1],
    delay: 0.42,
  ),
];

const _waypoint = <_Route>[
  _Route(
    color: AppColors.transitMetro,
    entry: 0.34,
    exit: 0.30,
    bend: 0.08,
    stops: [0.32, 0.76],
  ),
  _Route(
    color: AppColors.transitTram,
    entry: 0.70,
    exit: 0.66,
    bend: -0.08,
    stops: [0.52],
    delay: 0.2,
  ),
];

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter({required this.scene, required this.progress});

  final AuthBandScene scene;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final routes = switch (scene) {
      AuthBandScene.arrival => _arrival,
      AuthBandScene.newRoute => _newRoute,
      AuthBandScene.waypoint => _waypoint,
    };

    // The upper region the ribbon is allowed to use. Everything below is
    // the title's.
    final field = Size(size.width, size.height * 0.62);

    for (final route in routes) {
      final t = ((progress - route.delay) / (1 - route.delay)).clamp(0.0, 1.0);
      if (t <= 0) continue;

      final path = _pathFor(route, field);
      final stroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        // Over a saturated blue the transit hues have to stay quiet or the
        // band starts competing with the form. This is the same colour the
        // map uses, at a third of its weight.
        ..color = route.color.withValues(alpha: 0.55);

      for (final metric in path.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * t), stroke);
      }

      _paintStops(canvas, path, route, t);
    }
  }

  Path _pathFor(_Route route, Size field) {
    final start = Offset(-6, field.height * route.entry);
    final end = Offset(field.width + 6, field.height * route.exit);
    final mid = Offset(
      (start.dx + end.dx) / 2,
      (start.dy + end.dy) / 2 + field.height * route.bend,
    );

    return Path()
      ..moveTo(start.dx, start.dy)
      ..quadraticBezierTo(
        // Pulled to twice the offset so the curve actually passes through
        // the midpoint rather than half way to it — a quadratic's control
        // point is not a point on the curve.
        mid.dx,
        mid.dy * 2 - (start.dy + end.dy) / 2,
        end.dx,
        end.dy,
      );
  }

  void _paintStops(Canvas canvas, Path path, _Route route, double t) {
    for (final metric in path.computeMetrics()) {
      for (final stop in route.stops) {
        // A dot appears only once the line has actually reached it.
        if (stop > t) continue;
        final tangent = metric.getTangentForOffset(metric.length * stop);
        if (tangent == null) continue;

        // How recently the line passed this dot, 0 at the moment of
        // arrival and 1 a beat later: the dot lands slightly oversized and
        // settles, so the stops read as being placed rather than as having
        // always been there.
        final settle = ((t - stop) / 0.12).clamp(0.0, 1.0);
        final radius = 3.4 + (1 - settle) * 2.2;

        canvas
          ..drawCircle(
            tangent.position,
            radius,
            Paint()..color = Colors.white.withValues(alpha: 0.16 * settle),
          )
          ..drawCircle(
            tangent.position,
            radius * 0.52,
            Paint()..color = Colors.white.withValues(alpha: 0.9),
          );
      }
    }
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.progress != progress || old.scene != scene;
}
