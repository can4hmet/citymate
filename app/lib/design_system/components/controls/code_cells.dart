import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Six digits in six cells.
///
/// **One real field under six drawn cells, not six fields.** Six separate
/// [TextField]s is the obvious build and it is the one that breaks: paste
/// puts all six digits in the first box, backspace on an empty box does
/// nothing, SMS autofill fills box one and stops, and a screen reader
/// announces six unlabelled inputs. Here a single hidden field holds the
/// whole code — so paste, autofill, backspace and selection behave the way
/// the platform intends — and the cells are a drawing of its contents.
///
/// The cells still have to *behave* like inputs, so the one holding the
/// caret carries a lit border, a glow and a blinking bar. Each digit lands
/// with a small overshoot, which is the only feedback there is that a
/// keystroke registered on a field with no visible cursor of its own.
class CodeCells extends StatefulWidget {
  const CodeCells({
    required this.controller,
    required this.onCompleted,
    super.key,
    this.enabled = true,
    this.hasError = false,
    this.isVerified = false,
  });

  final TextEditingController controller;

  /// Fired the moment the sixth digit lands. Submitting on completion is
  /// the whole point of a code field: a "Doğrula" button pressed after
  /// typing six digits is a button pressed by everyone, every time, for no
  /// decision.
  final ValueChanged<String> onCompleted;

  final bool enabled;

  /// Turns every cell red and knocks the row sideways once. Set after a
  /// rejected code, cleared by the caller on the next keystroke.
  final bool hasError;

  /// Runs the confirmation flush. Set once the server has accepted the
  /// code, before the screen navigates away — otherwise the last thing the
  /// user sees is six boxes and an abrupt route change.
  final bool isVerified;

  static const int length = 6;

  @override
  State<CodeCells> createState() => _CodeCellsState();
}

class _CodeCellsState extends State<CodeCells> with TickerProviderStateMixin {
  final FocusNode _focus = FocusNode();

  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  );

  /// Sweeps left to right across the six cells when the code is accepted,
  /// one cell after another, so the confirmation reads as the row being
  /// checked rather than as a colour change.
  late final AnimationController _flush = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onChanged);
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(CodeCells oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasError && !oldWidget.hasError && !context.reducedMotion) {
      unawaited(_shake.forward(from: 0));
      unawaited(HapticFeedback.heavyImpact());
    }
    if (widget.isVerified && !oldWidget.isVerified) {
      unawaited(HapticFeedback.mediumImpact());
      if (context.reducedMotion) {
        _flush.value = 1;
      } else {
        unawaited(_flush.forward(from: 0));
      }
    }
  }

  void _onFocusChanged() => setState(() {});

  void _onChanged() {
    setState(() {});
    final text = widget.controller.text;
    if (text.length == CodeCells.length) widget.onCompleted(text);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _focus
      ..removeListener(_onFocusChanged)
      ..dispose();
    _shake.dispose();
    _flush.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final digits = widget.controller.text;

    return Semantics(
      label: 'Altı haneli doğrulama kodu',
      textField: true,
      value: digits,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _focus.requestFocus : null,
        child: Stack(
          children: [
            // The real input, held at zero opacity rather than removed:
            // an [Offstage] or a zero-size box stops the platform offering
            // SMS autofill at all, because there is nothing on screen for
            // it to fill.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  enabled: widget.enabled,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  // Both hints: Android reads the SMS one, iOS the generic
                  // one-time-code hint, and neither ignores the other.
                  autofillHints: const [
                    AutofillHints.oneTimeCode,
                    AutofillHints.telephoneNumberDevice,
                  ],
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(CodeCells.length),
                  ],
                  showCursor: false,
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: Listenable.merge([_shake, _flush]),
              builder: (context, _) {
                final s = _shake.value;
                final dx = s == 0 || s == 1
                    ? 0.0
                    : math.sin(s * math.pi * 5) * 9 * (1 - s);
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: _CellRow(
                    digits: digits,
                    focused: _focus.hasFocus,
                    enabled: widget.enabled,
                    hasError: widget.hasError,
                    flush: _flush.value,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CellRow extends StatelessWidget {
  const _CellRow({
    required this.digits,
    required this.focused,
    required this.enabled,
    required this.hasError,
    required this.flush,
  });

  final String digits;
  final bool focused;
  final bool enabled;
  final bool hasError;
  final double flush;

  @override
  Widget build(BuildContext context) {
    // Measured rather than fixed, and it gives up the gap before it gives
    // up the cell. Six 56px boxes with 10px gaps need 386px; the narrowest
    // screen in the target range hands this row 232. §1.6 item 5 rules out
    // solving that by overflowing.
    //
    // **The width has no lower clamp, and that is the fix rather than an
    // omission.** Clamping it up to a comfortable minimum is what a row of
    // fixed boxes does when it does not fit, and the result is a Row wider
    // than its constraints — the yellow-and-black bar. The order here is:
    // take the full gap if there is room, halve it if there is not, then let
    // the cells take exactly what is left.
    return LayoutBuilder(
      builder: (context, constraints) {
        const count = CodeCells.length;
        const comfortableGap = 10.0;
        const tightGap = 5.0;
        const maxCellWidth = 56.0;

        final available = constraints.maxWidth;
        double widthFor(double gap) =>
            ((available - gap * (count - 1)) / count).clamp(0.0, maxCellWidth);

        var gap = comfortableGap;
        var width = widthFor(gap);
        // 38 is where a digit at the heading size stops sitting comfortably
        // inside its box. Below that, the gap is worth less than the cell.
        if (width < 38) {
          gap = tightGap;
          width = widthFor(gap);
        }
        final height = width * 1.24;

        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) SizedBox(width: gap),
              _Cell(
                width: width,
                height: height,
                digit: i < digits.length ? digits[i] : null,
                isActive: focused && i == digits.length,
                enabled: enabled,
                hasError: hasError,
                // Each cell's share of the sweep: cell 0 flushes first,
                // cell 5 last, over the first 70% of the animation.
                flush: ((flush - i * 0.06) / 0.7).clamp(0.0, 1.0),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Cell extends StatefulWidget {
  const _Cell({
    required this.width,
    required this.height,
    required this.digit,
    required this.isActive,
    required this.enabled,
    required this.hasError,
    required this.flush,
  });

  final double width;
  final double height;
  final String? digit;
  final bool isActive;
  final bool enabled;
  final bool hasError;
  final double flush;

  @override
  State<_Cell> createState() => _CellState();
}

class _CellState extends State<_Cell> with TickerProviderStateMixin {
  /// The digit's arrival: scales from 60% with a slight overshoot.
  late final AnimationController _land = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: widget.digit == null ? 0 : 1,
  );

  late final AnimationController _caret = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  /// Whether the caret is allowed to blink at all.
  ///
  /// Two ways it is not. Reduced motion is the obvious one. The other is
  /// [EditableText.debugDeterministicCursor], the flag Flutter's own text
  /// cursor checks for exactly this situation: a blink is an animation with
  /// no end, so any test that calls `pumpAndSettle` on a screen showing one
  /// waits forever. Holding the caret solid there is what Flutter does with
  /// its own, and it is honest — the caret is still drawn, it just stops
  /// switching off.
  bool get _mayBlink =>
      !EditableText.debugDeterministicCursor && !context.reducedMotion;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncCaret();
  }

  @override
  void didUpdateWidget(_Cell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.digit != oldWidget.digit) {
      if (widget.digit == null) {
        _land.value = 0;
      } else {
        unawaited(_land.forward(from: 0));
      }
    }
    if (widget.isActive != oldWidget.isActive) _syncCaret();
  }

  void _syncCaret() {
    if (widget.isActive && _mayBlink) {
      if (!_caret.isAnimating) unawaited(_caret.repeat());
      return;
    }
    _caret
      ..stop()
      // 0 is the visible half of the blink, so a caret that cannot blink is
      // a caret that is simply on.
      ..value = 0;
  }

  @override
  void dispose() {
    _land.dispose();
    _caret.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: Listenable.merge([_land, _caret]),
      builder: (context, _) {
        // A back-out curve: 0 → 1.08 → 1. The overshoot is what makes a
        // keystroke feel received on a field with no cursor of its own.
        final t = Curves.easeOutBack.transform(_land.value.clamp(0.0, 1.0));
        return SizedBox(
          width: widget.width,
          height: widget.height,
          child: CustomPaint(
            painter: _CellPainter(
              isActive: widget.isActive,
              filled: widget.digit != null,
              enabled: widget.enabled,
              hasError: widget.hasError,
              flush: widget.flush,
              caret: _caret.value,
              fill: colors.surfaceMuted,
              border: colors.border,
              errorColor: colors.error,
              successColor: colors.success,
              isDark: isDark,
            ),
            child: Center(
              // scaleDown, so a digit at an enlarged text scale shrinks to
              // fit a cell that has already shrunk to fit the screen rather
              // than pushing the box taller than the row it is in.
              child: widget.digit == null
                  ? const SizedBox.shrink()
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Transform.scale(
                        scale: 0.6 + 0.4 * t,
                        child: Opacity(
                          opacity: _land.value.clamp(0.0, 1.0),
                          child: Text(
                            widget.digit!,
                            style: AppTextStyles.headingLarge.copyWith(
                              color: widget.hasError
                                  ? colors.error
                                  : colors.textPrimary,
                              fontFeatures: const [
                                // Tabular figures, so a 1 occupies the same
                                // width as an 8 and the row does not twitch
                                // as digits land.
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        );
      },
    );
  }
}

class _CellPainter extends CustomPainter {
  const _CellPainter({
    required this.isActive,
    required this.filled,
    required this.enabled,
    required this.hasError,
    required this.flush,
    required this.caret,
    required this.fill,
    required this.border,
    required this.errorColor,
    required this.successColor,
    required this.isDark,
  });

  final bool isActive;
  final bool filled;
  final bool enabled;
  final bool hasError;
  final double flush;
  final double caret;
  final Color fill;
  final Color border;
  final Color errorColor;
  final Color successColor;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));

    final baseAlpha = enabled ? (isDark ? 0.5 : 0.7) : (isDark ? 0.22 : 0.4);
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Color.lerp(
          fill.withValues(alpha: baseAlpha),
          successColor.withValues(alpha: 0.30),
          flush,
        )!,
    );

    if (isActive && !hasError) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = AppColors.brand.withValues(alpha: 0.28)
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 12),
      );
    }

    final strokeWidth = isActive ? 2.0 : 1.3;
    final strokeRect = rrect.deflate(strokeWidth / 2);

    if (isActive && !hasError) {
      canvas.drawRRect(
        strokeRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.gradientTop, AppColors.gradientBottom],
          ).createShader(rect),
      );
    } else {
      final color = hasError
          ? errorColor
          : flush > 0
          ? Color.lerp(border, successColor, flush)!
          : filled
          ? AppColors.brand.withValues(alpha: 0.55)
          : border.withValues(alpha: enabled ? 0.8 : 0.4);
      canvas.drawRRect(
        strokeRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = color,
      );
    }

    if (!isActive || filled) return;

    // The caret: a bar on a square wave, not a fade. A fading cursor reads
    // as a loading hint; a hard blink reads as "type here".
    final visible = caret < 0.5;
    if (!visible) return;
    final barHeight = size.height * 0.42;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: 2,
          height: barHeight,
        ),
        const Radius.circular(1),
      ),
      Paint()..color = AppColors.brand,
    );
  }

  @override
  bool shouldRepaint(_CellPainter oldDelegate) =>
      oldDelegate.isActive != isActive ||
      oldDelegate.filled != filled ||
      oldDelegate.enabled != enabled ||
      oldDelegate.hasError != hasError ||
      oldDelegate.flush != flush ||
      (isActive && oldDelegate.caret != caret) ||
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.isDark != isDark;
}
