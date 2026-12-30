import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/controls/orbit_dots.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum PulseButtonVariant {
  /// The one way forward on a screen. Brand gradient, glow, specular sweep.
  primary,

  /// A real alternative to the primary action, not a lesser one. A
  /// translucent fill with a live border — an outline alone disappears on
  /// glass, which is where these live.
  secondary,

  /// A link that happens to be button-shaped. No fill, no border.
  quiet,
}

/// The only button in the auth flow, rebuilt from nothing rather than
/// restyled from Material.
///
/// Material's [ElevatedButton] brings a state layer, a ripple, an elevation
/// model and a shape system that all have to be argued down before anything
/// can be drawn on top; what is left after winning those arguments is a
/// [GestureDetector] and a [DecoratedBox], which is what this is.
///
/// Four things it does that a themed Material button does not, each taken
/// from a Uiverse element and adapted rather than copied:
///
/// * **A specular sweep crosses the face on press.** A narrow white band
///   travels left to right, once, per press. This is the shine every
///   "shiny/gradient button" on Uiverse builds with a skewed `::before` and
///   a `left: -100% → 200%` transition; here it is a [LinearGradient] whose
///   stops are driven by the press controller.
/// * **The border thickens while held.** Straight from
///   `ShadowShahriar/nervous-goat-3`, whose entire `:active` rule is
///   `--border-width: 5px`. It is a tiny detail and it is the difference
///   between a button that responds and one that feels like a physical
///   thing being pushed.
/// * **The glow is the button's own colour, and only while it can be
///   pressed.** Uiverse's glowing buttons all use a blurred shadow in the
///   element's own hue. A disabled control that still glows is a lie about
///   whether it works.
/// * **Loading is three dots on an orbit, not a spinner.** CLAUDE.md §1.2
///   bans "yükleniyor durumunda ekranın ortasında dönen sade bir halka",
///   and a [CircularProgressIndicator] dropped into a button is that ring
///   at a smaller size.
class PulseButton extends StatefulWidget {
  const PulseButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = PulseButtonVariant.primary,
    this.isLoading = false,
    this.leadingIcon,
    this.trailingIcon,
    this.tone,
  });

  final String label;
  final VoidCallback? onPressed;
  final PulseButtonVariant variant;
  final bool isLoading;
  final IconData? leadingIcon;

  /// A glyph after the label, for a button that carries the user onward
  /// rather than confirming something in place. Only one button per screen
  /// ever gets one — an arrow on two buttons says neither is the way out.
  final IconData? trailingIcon;

  /// Overrides the accent for a secondary or quiet button. Used by the one
  /// destructive action in the flow ("Hesabı sil"), which must not look
  /// like every other button that merely continues.
  final Color? tone;

  @override
  State<PulseButton> createState() => _PulseButtonState();
}

class _PulseButtonState extends State<PulseButton>
    with TickerProviderStateMixin {
  static const double _height = 54;
  static const double _radius = 16;

  /// Settles to 97%. Below about 95% a wide button visibly detaches from
  /// the fields above it, which reads as a bug rather than as a press.
  static const double _pressedScale = 0.97;

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    reverseDuration: const Duration(milliseconds: 260),
  );

  /// Runs once per press and is not reversed — a shine that travelled back
  /// across the button on release would look like a mistake.
  late final AnimationController _sweep = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  bool get _isEnabled => widget.onPressed != null && !widget.isLoading;

  @override
  void dispose() {
    _press.dispose();
    _sweep.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (!_isEnabled) return;
    unawaited(_press.forward());
    if (widget.variant == PulseButtonVariant.primary &&
        !context.colors.highContrast &&
        !context.reducedMotion) {
      unawaited(_sweep.forward(from: 0));
    }
  }

  void _onTapUp(TapUpDetails _) => unawaited(_press.reverse());
  void _onTapCancel() => unawaited(_press.reverse());

  void _onTap() {
    if (!_isEnabled) return;
    // Light, not medium: this fires on every button in the flow, and a
    // heavier tick on a form field's submit button starts to feel like the
    // phone is complaining.
    unawaited(HapticFeedback.lightImpact());
    widget.onPressed!.call();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = widget.tone ?? colors.accent;

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        onTap: _isEnabled ? _onTap : null,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: Listenable.merge([_press, _sweep]),
          builder: (context, _) {
            final held = Curves.easeOut.transform(_press.value);
            return Transform.scale(
              scale: 1 - (1 - _pressedScale) * held,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: _height,
                  minWidth: 44,
                ),
                child: CustomPaint(
                  painter: _ButtonSurfacePainter(
                    variant: widget.variant,
                    enabled: _isEnabled,
                    held: held,
                    sweep: _sweep.value,
                    accent: accent,
                    surface: widget.variant == PulseButtonVariant.quiet
                        ? colors.surface
                        : colors.surfaceMuted,
                    border: colors.border,
                    contrastBrand: colors.highContrast ? colors.brand : null,
                    isDark: isDark,
                    radius: _radius,
                  ),
                  // **widthFactor: 1**, so the button can be sized to its
                  // label when a caller wants that. A bare Center expands to
                  // whatever width it is offered, which under the loose
                  // constraints of an Align meant "as wide as the card" —
                  // the wrapping Align had no effect at all. Under the tight
                  // constraints of a stretched Column the factor is ignored
                  // and the button still fills the row, which is what every
                  // other caller wants.
                  child: Center(
                    widthFactor: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 4,
                      ),
                      child: widget.isLoading
                          ? OrbitDots(color: _foreground(context, accent))
                          : _Label(
                              label: widget.label,
                              leadingIcon: widget.leadingIcon,
                              trailingIcon: widget.trailingIcon,
                              color: _foreground(context, accent),
                              // The trailing arrow leans into the press,
                              // as if the button is already going.
                              nudge: held * 3,
                            ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Color _foreground(BuildContext context, Color accent) {
    final colors = context.colors;
    if (!_isEnabled) return colors.textTertiary;
    return switch (widget.variant) {
      PulseButtonVariant.primary => colors.onBrand,
      PulseButtonVariant.secondary => colors.textPrimary,
      PulseButtonVariant.quiet => accent,
    };
  }
}

class _Label extends StatelessWidget {
  const _Label({
    required this.label,
    required this.leadingIcon,
    required this.trailingIcon,
    required this.color,
    required this.nudge,
  });

  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color color;
  final double nudge;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (leadingIcon != null) ...[
          Icon(leadingIcon, size: 18, color: color),
          const SizedBox(width: 10),
        ],
        // Flexible, not a bare Text. Turkish labels run long ("Doğrulama
        // kodunu tekrar gönder") and a fixed Text inside a min-size Row
        // overflows the button rather than wrapping — §1.6 item 5.
        Flexible(
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: AppTextStyles.body
                .weighted(FontWeight.w800)
                .copyWith(
                  color: color,
                  letterSpacing: 0.1,
                ),
          ),
        ),
        if (trailingIcon != null) ...[
          const SizedBox(width: 10),
          Transform.translate(
            offset: Offset(nudge, 0),
            child: Icon(trailingIcon, size: 18, color: color),
          ),
        ],
      ],
    );
  }
}

/// Paints fill, border, glow and the press sweep in one pass.
class _ButtonSurfacePainter extends CustomPainter {
  const _ButtonSurfacePainter({
    required this.variant,
    required this.enabled,
    required this.held,
    required this.sweep,
    required this.accent,
    required this.surface,
    required this.border,
    required this.contrastBrand,
    required this.isDark,
    required this.radius,
  });

  final PulseButtonVariant variant;
  final bool enabled;
  final double held;
  final double sweep;
  final Color accent;
  final Color surface;
  final Color border;
  final Color? contrastBrand;
  final bool isDark;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // An opaque background keeps label contrast stable over photos and
    // during presses. The outline separates a deep blue action from dark UI.
    if (contrastBrand case final brand?) {
      final primary = variant == PulseButtonVariant.primary && enabled;
      canvas.drawRRect(rrect, Paint()..color = primary ? brand : surface);
      if (variant != PulseButtonVariant.quiet) {
        canvas.drawRRect(
          rrect.deflate(1),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = enabled ? accent : border,
        );
      }
      return;
    }

    switch (variant) {
      case PulseButtonVariant.primary:
        _paintPrimary(canvas, rect, rrect);
      case PulseButtonVariant.secondary:
        _paintSecondary(canvas, rect, rrect);
      case PulseButtonVariant.quiet:
        _paintQuiet(canvas, rrect);
    }
  }

  void _paintPrimary(Canvas canvas, Rect rect, RRect rrect) {
    if (!enabled) {
      // Deliberately hollow rather than a greyed-out gradient. A dimmed
      // version of the live control still reads as the live control at a
      // glance; an outline does not.
      canvas
        ..drawRRect(
          rrect,
          Paint()..color = surface.withValues(alpha: isDark ? 0.5 : 0.7),
        )
        ..drawRRect(
          rrect.deflate(0.75),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = border.withValues(alpha: 0.6),
        );
      return;
    }

    canvas
      // Glow first, under everything. Tightens as the button is held, the
      // way a real light source does when something is pressed toward it.
      ..drawRRect(
        rrect.shift(Offset(0, 6 - 3 * held)),
        Paint()
          ..color = accent.withValues(
            alpha: (isDark ? 0.42 : 0.32) * (1 - 0.3 * held),
          )
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, 16 - 5 * held),
      )
      ..drawRRect(
        rrect,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.gradientTop,
              AppColors.gradientMid,
              AppColors.gradientBottom,
            ],
          ).createShader(rect),
      )
      // The lit top edge every physical button has, and the shadowed
      // bottom one. One pixel each; without them the gradient reads as
      // printed on rather than lit.
      ..drawRRect(
        rrect.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: 0.45),
              Colors.white.withValues(alpha: 0),
              Colors.black.withValues(alpha: 0.18),
            ],
            stops: const [0, 0.5, 1],
          ).createShader(rect),
      );

    if (sweep > 0 && sweep < 1) {
      // A narrow band travelling from just off the left edge to just off
      // the right. The band is the same width as roughly a fifth of the
      // button, which is what keeps it reading as a highlight rather than
      // as the button changing colour.
      final t = Curves.easeInOut.transform(sweep);
      final centre = -0.25 + t * 1.5;
      canvas
        ..save()
        ..clipRRect(rrect)
        ..drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.plus
            ..shader = LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: 0.26 * math.sin(t * math.pi)),
                Colors.white.withValues(alpha: 0),
              ],
              stops: [
                (centre - 0.12).clamp(0.0, 1.0),
                centre.clamp(0.0, 1.0),
                (centre + 0.12).clamp(0.0, 1.0),
              ],
            ).createShader(rect),
        )
        ..restore();
    }
  }

  void _paintSecondary(Canvas canvas, Rect rect, RRect rrect) {
    final alpha = enabled ? (isDark ? 0.55 : 0.75) : (isDark ? 0.3 : 0.5);
    canvas.drawRRect(rrect, Paint()..color = surface.withValues(alpha: alpha));

    // Held: the border thickens rather than the fill darkening. Taken from
    // ShadowShahriar's `:active { --border-width: 5px }`.
    final width = 1.5 + 1.2 * held;
    canvas.drawRRect(
      rrect.deflate(width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = enabled
            ? Color.lerp(border, accent, 0.15 + 0.55 * held)!
            : border.withValues(alpha: 0.5),
    );
  }

  void _paintQuiet(Canvas canvas, RRect rrect) {
    if (held <= 0) return;
    canvas.drawRRect(
      rrect,
      Paint()..color = accent.withValues(alpha: 0.10 * held),
    );
  }

  @override
  bool shouldRepaint(_ButtonSurfacePainter oldDelegate) =>
      oldDelegate.held != held ||
      oldDelegate.sweep != sweep ||
      oldDelegate.enabled != enabled ||
      oldDelegate.variant != variant ||
      oldDelegate.accent != accent ||
      oldDelegate.surface != surface ||
      oldDelegate.border != border ||
      oldDelegate.contrastBrand != contrastBrand ||
      oldDelegate.isDark != isDark;
}
