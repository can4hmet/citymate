import 'dart:async';
import 'dart:ui' as ui;

import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Light or dark, as a switch you have used a thousand times.
///
/// **The shape is the platform's, the picture inside it is the point.** A
/// pill with a knob that slides is the one control everybody already knows
/// how to read, which is exactly why it is right for a setting this
/// ordinary. What makes it worth looking at is what the pill and the knob
/// *are*: at night a slate sky with a crescent moon and a scatter of stars;
/// by day a brand-blue sky with the sun risen to the other end and clouds
/// drifted across. The knob does not swap one icon for another — the
/// crescent fills in to become the sun as it travels.
///
/// Adapted from `mighty-fireant-46` by juanpabl0svn on uiverse.io, itself a
/// variation of `splendid-liger-23` by Alex Ruiz (MIT). The mechanics are
/// theirs — the sliding crescent-to-sun knob, the stars that become clouds —
/// and two things are ours: the day sky is the brand's own light blue rather
/// than a generic one, and the night sky sits on the same desaturated hue
/// every other surface in the app is built from (§10).
///
/// **It sets a theme rather than cycling through three.** `ThemeMode.system`
/// is a real answer and it lives in Ayarlar → Görünüm, where there is room
/// to say what it means. A two-state control cannot express three states
/// honestly, so this one shows the theme you are *in* and switches to its
/// opposite — which is the only thing a person tapping a switch expects.
class ThemeToggle extends ConsumerStatefulWidget {
  const ThemeToggle({super.key, this.width = 52});

  /// The pill's drawn width. Its height, the knob and everything on the sky
  /// are proportions of this, so one number sizes the whole control.
  final double width;

  /// The pill's aspect, from the reference: 3.5em by 2em.
  static const double _aspect = 2 / 3.5;

  @override
  ConsumerState<ThemeToggle> createState() => _ThemeToggleState();
}

class _ThemeToggleState extends ConsumerState<ThemeToggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    // The reference's own half-second. Long enough that the knob is seen to
    // travel rather than to jump, short enough that the theme underneath
    // has already finished changing when it lands.
    duration: const Duration(milliseconds: 500),
  );

  bool _started = false;
  bool _pressed = false;

  /// 1 is day. The knob starts at night on the left, which is the
  /// reference's unchecked state.
  double get _target => Theme.of(context).brightness == Brightness.dark ? 0 : 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      // Arrives already showing the theme it is in. Animating on the first
      // frame would be the switch reporting a change that never happened.
      _slide.value = _target;
      return;
    }
    if (context.reducedMotion) {
      _slide.value = _target;
      return;
    }
    unawaited(
      _slide.animateTo(_target, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _toggle() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    unawaited(HapticFeedback.selectionClick());
    unawaited(
      ref
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final still = context.reducedMotion;
    final height = widget.width * ThemeToggle._aspect;

    return Semantics(
      button: true,
      toggled: !dark,
      label: dark ? 'Açık temaya geçin' : 'Koyu temaya geçin',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: _toggle,
        // The pill is 30 points tall and §1.6 wants 44 to aim at, so the
        // target is padded rather than the control fattened.
        child: SizedBox(
          width: widget.width + 8,
          height: 44,
          child: Center(
            child: AnimatedScale(
              duration: still
                  ? Duration.zero
                  : const Duration(milliseconds: 120),
              scale: _pressed && !still ? 0.94 : 1,
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _slide,
                  builder: (context, _) => CustomPaint(
                    painter: _SkySwitchPainter(day: _slide.value),
                    size: Size(widget.width, height),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sky, the knob, and the weather.
///
/// Everything is expressed against the reference's 59.5 × 34 pixel pill and
/// scaled, so the proportions survive at any size the rail asks for.
class _SkySwitchPainter extends CustomPainter {
  const _SkySwitchPainter({required this.day});

  /// 0 is night, 1 is day.
  final double day;

  /// The reference's own width, which every offset below is measured in.
  static const double _referenceWidth = 59.5;

  /// The night sky. The reference's own slate, moved onto the hue every
  /// other surface in this app is built from (§10).
  static const Color _night = Color(0xFF182231);

  /// The day sky: the brand's light blue rather than a stock one, so the
  /// switch belongs to this product.
  static const Color _day = AppColors.gradientTop;

  /// The moon, and the sun.
  static const Color _moon = Color(0xFFECECD9);
  static const Color _sun = Color(0xFFEFDF2B);

  /// The stars, in reference pixels from the top-right of the pill.
  static const List<Offset> _stars = [
    Offset.zero,
    Offset(-7, 10),
    Offset(8, 15),
    Offset(-17, 1),
    Offset(-20, 10),
    Offset(-7, 23),
    Offset(-15, 25),
  ];

  /// The clouds: offset and radius, in the same reference pixels.
  static const List<(Offset, double)> _clouds = [
    (Offset.zero, 5),
    (Offset(-12, 0), 5),
    (Offset(-6, 0), 6.6),
    (Offset(5, 15), 6),
    (Offset(1, 17), 5),
    (Offset(10, 17), 5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / _referenceWidth;
    final radius = size.height / 2;
    final pill = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );

    canvas
      ..save()
      ..clipRRect(pill)
      ..drawRRect(pill, Paint()..color = Color.lerp(_night, _day, day)!);

    _paintWeather(canvas, size, unit);
    _paintKnob(canvas, size, unit, radius);

    canvas.restore();
  }

  /// Stars at night, clouds by day, sliding the same way the knob does.
  ///
  /// They cross-fade rather than one replacing the other: the sky does not
  /// go empty halfway through the change.
  void _paintWeather(Canvas canvas, Size size, double unit) {
    // The reference anchors both to the right of the pill and slides them
    // left as day arrives.
    final anchor = Offset(
      size.width * 0.80 - unit * 20 * day,
      size.height * 0.15,
    );

    if (day < 0.99) {
      final paint = Paint()
        ..color = const Color(0xFFE5F041).withValues(alpha: 1 - day);
      for (final star in _stars) {
        canvas.drawCircle(
          anchor + star * unit,
          unit * (1 + 0.4 * (1 - day)),
          paint,
        );
      }
    }

    if (day > 0.01) {
      final paint = Paint()..color = Colors.white.withValues(alpha: day);
      for (final (at, size) in _clouds) {
        canvas.drawCircle(anchor + at * unit, size * unit * day, paint);
      }
    }
  }

  /// The knob: a crescent that fills in as it crosses to the other end.
  void _paintKnob(Canvas canvas, Size size, double unit, double radius) {
    final knob = size.height * 0.70 / 2;
    final travel = size.width - radius * 2;
    final centre = Offset(radius + travel * day, size.height / 2);
    final body = Color.lerp(_moon, _sun, day)!;

    // The sun's glow, and only the sun's.
    if (day > 0.01) {
      canvas.drawCircle(
        centre,
        knob * 1.35,
        Paint()
          ..color = _sun.withValues(alpha: 0.55 * day)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 3.4),
      );
    }

    // The crescent is a bite taken out of the disc, and the bite travels
    // off the edge as the moon becomes the sun — which is the reference's
    // inset shadow growing its spread until nothing is left of the notch.
    final bite = Offset(unit * 8, unit * -4) * (1 + 3.2 * day);
    final bounds = Rect.fromCircle(center: centre, radius: knob * 4);
    canvas
      ..saveLayer(bounds, Paint())
      ..drawCircle(centre, knob, Paint()..color = body)
      ..drawCircle(
        centre + bite,
        knob,
        Paint()..blendMode = ui.BlendMode.clear,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_SkySwitchPainter old) => old.day != day;
}
