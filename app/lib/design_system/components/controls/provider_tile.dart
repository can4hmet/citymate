import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// One of the alternative ways in — Google, Apple, phone.
///
/// Three tiles side by side rather than three stacked full-width buttons.
/// Stacked, they read as three more primary actions and the form's own
/// submit button stops being the obvious one; side by side they read as
/// what they are, a set of equivalent alternatives.
///
/// **The press ripple starts where the finger landed.** Material's
/// [InkWell] does this too, and it is the one thing about [InkWell] worth
/// keeping — but it also brings a [Material] ancestor requirement, a
/// splash colour resolved from a theme this product does not use, and a
/// highlight rectangle that has to be argued down to nothing. Twenty lines
/// of painter is cheaper than that.
///
/// **Not glass**, even though it sits on glass. §10 forbids nesting
/// blurred surfaces: the card behind it is already a [BackdropFilter], and
/// a second one inside costs another full GPU pass to look almost
/// identical. A flat translucent fill over a blurred parent looks like
/// glass anyway, because the parent already did the work.
class ProviderTile extends StatefulWidget {
  const ProviderTile({
    required this.child,
    required this.label,
    required this.onPressed,
    required this.semanticLabel,
    super.key,
    this.enabled = true,
    this.isBusy = false,
  });

  /// The provider's own mark, at 24px. Never a redrawn approximation —
  /// both Google and Apple enforce exact artwork at review.
  final Widget child;

  /// The caption under the tile. One word, because three captions have to
  /// fit across a phone.
  final String label;

  /// What a screen reader announces. Longer than [label] on purpose: "Google"
  /// read out on its own does not say what pressing it does, and the caption
  /// has no room for the sentence that would.
  final String semanticLabel;

  final VoidCallback onPressed;
  final bool enabled;

  /// Set while this specific provider's request is in flight, so the other
  /// two can go quiet without the whole row disappearing.
  final bool isBusy;

  @override
  State<ProviderTile> createState() => _ProviderTileState();
}

class _ProviderTileState extends State<ProviderTile>
    with TickerProviderStateMixin {
  static const double _size = 62;
  static const double _radius = 20;

  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 120),
    reverseDuration: const Duration(milliseconds: 240),
  );

  late final AnimationController _ripple = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  Offset _rippleOrigin = Offset.zero;

  bool get _isEnabled => widget.enabled && !widget.isBusy;

  @override
  void dispose() {
    _press.dispose();
    _ripple.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    if (!_isEnabled) return;
    unawaited(_press.forward());
    if (context.reducedMotion) return;
    setState(() => _rippleOrigin = details.localPosition);
    unawaited(_ripple.forward(from: 0));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // **Sized from what it is given, capped at [_size].** Three tiles at a
    // fixed 62 plus their gaps need 218px; the narrowest screen in the
    // target range leaves this row 236 at the default text scale and less
    // once the captions grow. A fixed square answers that by overflowing,
    // which §1.6 item 5 rules out.
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth.isFinite
            ? math.min(_size, constraints.maxWidth)
            : _size;
        return _build(context, colors, isDark, side);
      },
    );
  }

  Widget _build(
    BuildContext context,
    AppColorScheme colors,
    bool isDark,
    double side,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The Semantics wraps only the tappable square, and it is a
        // container that excludes what is under it. Wrapped around the whole
        // Column instead, the caption's own Text node sits beside this one
        // and a screen reader reads the provider's name twice — and a
        // non-container Semantics contributes its label to whatever ancestor
        // node happens to exist rather than forming a node of its own, which
        // is what stops the control being findable by name at all.
        Semantics(
          button: true,
          enabled: _isEnabled,
          label: widget.semanticLabel,
          container: true,
          excludeSemantics: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: _onTapDown,
            onTapUp: (_) => unawaited(_press.reverse()),
            onTapCancel: () => unawaited(_press.reverse()),
            onTap: _isEnabled
                ? () {
                    unawaited(HapticFeedback.selectionClick());
                    widget.onPressed();
                  }
                : null,
            child: AnimatedBuilder(
              animation: Listenable.merge([_press, _ripple]),
              builder: (context, child) {
                final held = Curves.easeOut.transform(_press.value);
                return Transform.scale(
                  scale: 1 - 0.05 * held,
                  child: SizedBox(
                    width: side,
                    height: side,
                    child: CustomPaint(
                      painter: _TilePainter(
                        held: held,
                        ripple: _ripple.value,
                        rippleOrigin: _rippleOrigin,
                        enabled: _isEnabled,
                        fill: colors.surfaceMuted,
                        border: colors.border,
                        isDark: isDark,
                        radius: _radius,
                      ),
                      child: Center(
                        child: widget.isBusy
                            ? _TinyPulse(color: colors.brand)
                            : Opacity(
                                opacity: widget.enabled ? 1 : 0.4,
                                child: child,
                              ),
                      ),
                    ),
                  ),
                );
              },
              child: widget.child,
            ),
          ),
        ),
        const SizedBox(height: 7),
        // Excluded: it repeats the name the tile above it already announces,
        // and a screen reader reading "Google, Google ile giriş yapın" is
        // worse than either half alone.
        ExcludeSemantics(
          child: Text(
            widget.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              color: _isEnabled ? colors.textTertiary : colors.hairline,
            ),
          ),
        ),
      ],
    );
  }
}

class _TilePainter extends CustomPainter {
  const _TilePainter({
    required this.held,
    required this.ripple,
    required this.rippleOrigin,
    required this.enabled,
    required this.fill,
    required this.border,
    required this.isDark,
    required this.radius,
  });

  final double held;
  final double ripple;
  final Offset rippleOrigin;
  final bool enabled;
  final Color fill;
  final Color border;
  final bool isDark;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    final baseAlpha = enabled ? (isDark ? 0.55 : 0.8) : (isDark ? 0.25 : 0.45);
    canvas
      ..drawRRect(rrect, Paint()..color = fill.withValues(alpha: baseAlpha))
      ..save()
      ..clipRRect(rrect);

    if (ripple > 0 && ripple < 1) {
      // Expands past the tile's diagonal and fades as it goes, so it never
      // stops at a visible edge.
      final reach = size.longestSide * 1.6;
      final t = Curves.easeOutCubic.transform(ripple);
      canvas.drawCircle(
        rippleOrigin,
        reach * t,
        Paint()..color = AppColors.brand.withValues(alpha: 0.24 * (1 - t)),
      );
    }

    canvas
      ..restore()
      // The border warms toward brand while held. The tile has no fill
      // change of its own, so this and the scale are the whole press.
      ..drawRRect(
        rrect.deflate(0.7),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = enabled
              ? Color.lerp(border, AppColors.brand, 0.55 * held)!
              : border.withValues(alpha: 0.45),
      );
  }

  @override
  bool shouldRepaint(_TilePainter oldDelegate) =>
      oldDelegate.held != held ||
      oldDelegate.ripple != ripple ||
      oldDelegate.rippleOrigin != rippleOrigin ||
      oldDelegate.enabled != enabled ||
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.isDark != isDark;
}

/// The in-flight state for a single provider: a dot breathing in place.
///
/// Small enough to sit where the provider's mark was, so the row does not
/// reflow while a redirect is being negotiated.
class _TinyPulse extends StatefulWidget {
  const _TinyPulse({required this.color});

  final Color color;

  @override
  State<_TinyPulse> createState() => _TinyPulseState();
}

class _TinyPulseState extends State<_TinyPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        return Container(
          width: 10 + 4 * t,
          height: 10 + 4 * t,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color.withValues(alpha: 0.45 + 0.45 * t),
          ),
        );
      },
    );
  }
}

/// The rule with a word in the middle that separates the form from the
/// alternatives.
///
/// Gradient hairlines rather than flat ones: they fade out at the card's
/// edges instead of running into the padding, which stops the divider
/// competing with the card's own lit border.
class OrDivider extends StatelessWidget {
  const OrDivider({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final line = colors.hairline;

    Widget rule({required bool fadeLeft}) => Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: fadeLeft
                ? [line.withValues(alpha: 0), line]
                : [line, line.withValues(alpha: 0)],
          ),
        ),
        child: const SizedBox(height: 1),
      ),
    );

    return Row(
      children: [
        rule(fadeLeft: true),
        // **Not Flexible.** A Flexible is a flex child, so the Row reserved
        // it an equal third alongside the two Expanded rules; the label used
        // only the ~50px it needed and the ~180px left over was dumped at
        // the end of the row, shifting the label and both rules bodily left.
        // As a plain child it takes its own width and the two rules split
        // everything else evenly, which is what actually centres it.
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            style: AppTextStyles.labelSmall.copyWith(
              color: colors.textTertiary,
            ),
          ),
        ),
        rule(fadeLeft: false),
      ],
    );
  }
}
