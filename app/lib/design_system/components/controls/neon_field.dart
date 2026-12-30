import 'dart:async';
import 'dart:math' as math;

import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The text input for the whole auth flow, drawn rather than decorated.
///
/// [InputDecorator] is Flutter's answer to this and it is the wrong shape
/// for what is wanted here: its border is one of four fixed classes, its
/// focus transition is a single hard-coded 200ms colour lerp, and the
/// gradient edge below cannot be expressed in it at all. What is left once
/// the decoration is stripped is [EditableText] plus a painter.
///
/// The three focus behaviours are ported from three separate Uiverse
/// inputs, because each solves a different half of the problem:
///
/// * **The rule under the box grows from its centre outward**, from
///   `LeonKohli/little-bulldog-27` (`transform: scaleX(0) → scaleX(1)`).
///   A border that merely changes colour tells you *that* something
///   happened; one that grows tells you *where*.
/// * **The whole box washes brighter**, from the same element's
///   `ui-input-highlight`. On glass this matters more than it does on a
///   white page: a focused field has to separate itself from a translucent
///   panel, and a 1px rule is not enough on its own.
/// * **The rule is a gradient, not a colour**, from
///   `Lucaasbre/blue-ape-11` (`border-image: linear-gradient(...)`). It is
///   the brand sweep, which is what ties the field to the button under it.
///
/// **The label stays above the box and never moves into it.** Material's
/// floating label is placeholder-as-label: before focus the field's name is
/// inside the box and nothing else is, and once you type it shrinks into
/// the border. That leaves a filled-in form with no labels left to scan,
/// and it fails outright for anyone who autofills or comes back to check
/// what they entered. A static label costs one line and never disappears.
class NeonField extends StatefulWidget {
  const NeonField({
    required this.label,
    super.key,
    this.controller,
    this.hint,
    this.helperText,
    this.validator,
    this.obscureText = false,
    this.enabled = true,
    this.keyboardType,
    this.onChanged,
    this.textInputAction,
    this.onSubmitted,
    this.focusNode,
    this.autofillHints,
    this.errorText,
    this.autofocus = false,
    this.inputFormatters,
    this.leadingIcon,
    this.labelAction,
  });

  final String label;

  /// A control sharing the label's line, pushed to the right edge.
  ///
  /// Exists for one case and earns the parameter for it: "Şifremi
  /// unuttum". As its own right-aligned row under the password field it
  /// cost a full 44px line and belonged to neither of the two controls it
  /// sat between. On the label's line it is unmistakably *this field's*
  /// escape hatch.
  final Widget? labelAction;

  /// A glyph inside the box, before the text.
  ///
  /// Not decoration and not a second label: it is a faster cue for the two
  /// fields people scan for rather than read — the address one and the
  /// secret one. Everything else does without, because a form where every
  /// row carries an icon has no emphasis left to spend.
  final IconData? leadingIcon;

  final TextEditingController? controller;

  /// An example of what goes in the box. Never a restatement of [label].
  final String? hint;

  final String? helperText;
  final String? Function(String? value)? validator;
  final bool obscureText;
  final bool enabled;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final Iterable<String>? autofillHints;

  /// An error decided elsewhere — usually the server's answer. Shown in
  /// place of the local validator's message, because a field that says
  /// "looks fine" under a failed submit is worse than saying nothing.
  final String? errorText;

  final bool autofocus;
  final List<TextInputFormatter>? inputFormatters;

  @override
  State<NeonField> createState() => _NeonFieldState();
}

class _NeonFieldState extends State<NeonField> with TickerProviderStateMixin {
  static const double _radius = 14;
  static const double _minHeight = 54;

  /// **Only ever the ones this field created itself**, and only these are
  /// disposed. The obvious shape — `late final _controller = widget.controller
  /// ?? TextEditingController()` with `if (widget.controller == null)
  /// dispose()` — reads as correct and is not, because it assumes the widget
  /// this State was created for is the widget it will die holding.
  ///
  /// It is not. Flutter matches a rebuilt child list to the existing elements
  /// by position and type, so when a form grows a row — an error notice
  /// appearing above the fields is exactly that — every unkeyed NeonField
  /// below it is handed the *next* field's widget. A State that captured the
  /// password field's externally-owned FocusNode in a `late final` then wakes
  /// up owning a widget whose `focusNode` is null, decides the node is its
  /// own, and disposes a node the screen is still holding. The screen's own
  /// dispose then throws.
  ///
  /// Reading through to `widget` every time and disposing only what is stored
  /// here is what [TextField] itself does, and it is right for the same
  /// reason.
  TextEditingController? _ownController;
  FocusNode? _ownFocusNode;

  TextEditingController get _controller =>
      widget.controller ?? (_ownController ??= TextEditingController());

  FocusNode get _focusNode =>
      widget.focusNode ?? (_ownFocusNode ??= FocusNode());

  late final AnimationController _focus = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    reverseDuration: const Duration(milliseconds: 200),
  );

  /// One shake, on the transition into an error state — never on every
  /// keystroke while the error persists, which would make the field
  /// unusable for the person trying to correct it.
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  bool _obscured = true;
  String? _liveError;
  bool _wasInError = false;

  @override
  void initState() {
    super.initState();
    _obscured = widget.obscureText;
    _focusNode.addListener(_onFocusChange);
    _controller.addListener(_onTextChange);
  }

  @override
  void didUpdateWidget(NeonField oldWidget) {
    super.didUpdateWidget(oldWidget);

    // The listeners follow whichever objects this field is now pointed at.
    // Without this, a re-matched element keeps listening to the previous
    // field's controller and reports its focus and its text as its own.
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _ownFocusNode)?.removeListener(_onFocusChange);
      _focusNode.addListener(_onFocusChange);
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _ownController)?.removeListener(_onTextChange);
      _controller.addListener(_onTextChange);
    }

    if (oldWidget.errorText != widget.errorText) _maybeShake();
  }

  void _onFocusChange() {
    if (_focusNode.hasFocus) {
      unawaited(_focus.forward());
    } else {
      unawaited(_focus.reverse());
      // Validate on blur as well as on change: a field left empty and
      // walked away from is exactly the case a change listener never sees.
      _revalidate();
    }
    setState(() {});
  }

  void _onTextChange() {
    _revalidate();
    setState(() {});
  }

  void _revalidate() {
    final validator = widget.validator;
    if (validator == null) return;
    // Nothing is said about an empty field the user has not finished with.
    // Errors on a form you have barely started are noise.
    final next = _controller.text.isEmpty && !_wasInError
        ? null
        : validator(_controller.text);
    if (next == _liveError) return;
    _liveError = next;
    _maybeShake();
  }

  void _maybeShake() {
    final inError = _effectiveError != null;
    if (inError && !_wasInError && !context.reducedMotion) {
      unawaited(_shake.forward(from: 0));
      unawaited(HapticFeedback.selectionClick());
    }
    _wasInError = inError;
  }

  String? get _effectiveError => widget.errorText ?? _liveError;

  bool get _isComplete =>
      widget.validator != null &&
      _controller.text.isNotEmpty &&
      widget.validator!(_controller.text) == null;

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _controller.removeListener(_onTextChange);
    // Only what this field made. See the field declarations for why the
    // ownership test cannot be `widget.focusNode == null`.
    _ownFocusNode?.dispose();
    _ownController?.dispose();
    _focus.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final error = _effectiveError;
    final helper = widget.helperText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _LabelLine(
          label: widget.label,
          action: widget.labelAction,
          focused: _focusNode.hasFocus,
          hasError: error != null,
        ),
        const SizedBox(height: 7),
        AnimatedBuilder(
          animation: Listenable.merge([_focus, _shake]),
          builder: (context, child) {
            // A decaying sine rather than a fixed left-right-left: the
            // motion has to read as *the field being knocked*, and a
            // constant-amplitude wobble reads as a loading state.
            final s = _shake.value;
            final dx = s == 0 || s == 1
                ? 0.0
                : math.sin(s * math.pi * 6) * 7 * (1 - s);
            return Transform.translate(
              offset: Offset(dx, 0),
              child: CustomPaint(
                painter: _FieldSurfacePainter(
                  focus: Curves.easeOutCubic.transform(_focus.value),
                  enabled: widget.enabled,
                  hasError: error != null,
                  isComplete: _isComplete,
                  contrastFocus: colors.highContrast ? colors.accent : null,
                  fill: colors.surfaceMuted,
                  border: colors.border,
                  errorColor: colors.error,
                  successColor: colors.success,
                  isDark: isDark,
                  radius: _radius,
                ),
                child: child,
              ),
            );
          },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: _minHeight),
            child: Row(
              children: [
                if (widget.leadingIcon != null) ...[
                  const SizedBox(width: 15),
                  _LeadingIcon(
                    icon: widget.leadingIcon!,
                    focus: _focus,
                    hasError: error != null,
                    enabled: widget.enabled,
                  ),
                ],
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: widget.leadingIcon == null ? 16 : 11,
                      right: 8,
                      top: 2,
                      bottom: 2,
                    ),
                    child: TextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      enabled: widget.enabled,
                      obscureText: widget.obscureText && _obscured,
                      keyboardType: widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      autofillHints: widget.autofillHints,
                      autofocus: widget.autofocus,
                      inputFormatters: widget.inputFormatters,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      cursorColor: colors.accent,
                      cursorRadius: const Radius.circular(1),
                      style: AppTextStyles.bodyLarge
                          .weighted(FontWeight.w600)
                          .copyWith(color: colors.textPrimary),
                      // Every part of Material's decoration is switched off
                      // deliberately: the painter above owns the fill, the
                      // border and the focus state, and leaving any of it
                      // on would double-draw.
                      decoration: InputDecoration(
                        isDense: true,
                        // **filled: false, explicitly.** The app's
                        // InputDecorationTheme sets `filled: true` with a
                        // white fill for the Material fields elsewhere in
                        // the product, and an InputDecoration inherits every
                        // property it does not name. What that painted was a
                        // second, paler box inside the well this widget
                        // draws — running from the leading icon to the
                        // reveal toggle, which is exactly the shape of the
                        // EditableText — and reading as a heavy inner
                        // border nobody asked for.
                        filled: false,
                        fillColor: Colors.transparent,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        errorBorder: InputBorder.none,
                        focusedErrorBorder: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                        hintText: widget.hint,
                        hintStyle: AppTextStyles.bodyLarge.copyWith(
                          color: colors.textTertiary,
                        ),
                        // Suppressed: the message lives under the box,
                        // where it can wrap to two lines without changing
                        // the box's height.
                        errorStyle: const TextStyle(height: 0, fontSize: 0),
                      ),
                    ),
                  ),
                ),
                if (widget.obscureText)
                  _RevealToggle(
                    obscured: _obscured,
                    enabled: widget.enabled,
                    onChanged: (v) => setState(() => _obscured = v),
                  )
                else if (_isComplete)
                  _ValidTick(color: colors.success),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
        // Reserved height would be wrong here: with six fields on the
        // sign-up form, six permanently empty message rows push the submit
        // button off a small screen. The rows below appear and the form
        // grows, which is what an error should cost.
        if (error != null)
          _Message(text: error, color: colors.error, icon: AppIcons.emptyError)
        else if (helper != null)
          _Message(text: helper, color: colors.textTertiary, icon: null),
      ],
    );
  }
}

class _LabelLine extends StatelessWidget {
  const _LabelLine({
    required this.label,
    required this.action,
    required this.focused,
    required this.hasError,
  });

  final String label;
  final Widget? action;
  final bool focused;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final color = hasError
        ? colors.error
        : focused
        ? colors.accent
        : colors.textSecondary;

    // **Both halves are Flexible, and the label is not Expanded.** Expanded
    // takes every pixel the Row has and leaves the action to overflow — on a
    // 320px screen at 1.3x text scale that is "Şifremi unuttum" hanging 53px
    // past the card. spaceBetween keeps the label left and the action right
    // without either of them claiming the whole line.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            style: AppTextStyles.label.copyWith(color: color),
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (action != null) Flexible(child: action!),
      ],
    );
  }
}

/// Tints from quiet to brand as the field takes focus, and jumps to the
/// error colour when there is one.
class _LeadingIcon extends StatelessWidget {
  const _LeadingIcon({
    required this.icon,
    required this.focus,
    required this.hasError,
    required this.enabled,
  });

  final IconData icon;
  final Animation<double> focus;
  final bool hasError;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedBuilder(
      animation: focus,
      builder: (context, _) {
        final resting = enabled ? colors.textTertiary : colors.hairline;
        final color = hasError
            ? colors.error
            : Color.lerp(resting, colors.accent, focus.value)!;
        return Icon(icon, size: 19, color: color);
      },
    );
  }
}

/// The show/hide control for a password field.
///
/// Its own widget rather than an [IconButton] for one reason: a 44×44 tap
/// target with no Material ink splash and no 48px minimum padding, so it
/// fits a 54px-tall box without forcing the box taller.
class _RevealToggle extends StatelessWidget {
  const _RevealToggle({
    required this.obscured,
    required this.enabled,
    required this.onChanged,
  });

  final bool obscured;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      label: obscured ? 'Şifreyi göster' : 'Şifreyi gizle',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(!obscured) : null,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) => ScaleTransition(
                scale: Tween<double>(begin: 0.7, end: 1).animate(animation),
                child: FadeTransition(opacity: animation, child: child),
              ),
              child: Icon(
                obscured ? AppIcons.reveal : AppIcons.conceal,
                key: ValueKey(obscured),
                size: 19,
                color: enabled ? colors.textTertiary : colors.hairline,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The quiet confirmation that a field is now acceptable. Draws itself in
/// rather than appearing, so it registers without a sound.
class _ValidTick extends StatelessWidget {
  const _ValidTick({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => SizedBox(
        width: 22,
        height: 22,
        child: CustomPaint(
          painter: _TickPainter(progress: t, color: color),
        ),
      ),
    );
  }
}

class _TickPainter extends CustomPainter {
  const _TickPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // The three points of a check, drawn as two segments so the stroke can
    // be revealed along its own length — the Flutter equivalent of CSS's
    // `stroke-dasharray` / `stroke-dashoffset` pair, which is how every
    // animated check on Uiverse is built.
    final a = Offset(w * 0.22, h * 0.52);
    final b = Offset(w * 0.42, h * 0.72);
    final c = Offset(w * 0.78, h * 0.30);

    final firstLength = (b - a).distance;
    final total = firstLength + (c - b).distance;
    final drawn = total * progress;

    final path = Path()..moveTo(a.dx, a.dy);
    if (drawn <= firstLength) {
      final t = firstLength == 0 ? 0.0 : drawn / firstLength;
      path.lineTo(a.dx + (b.dx - a.dx) * t, a.dy + (b.dy - a.dy) * t);
    } else {
      final t = ((drawn - firstLength) / (c - b).distance).clamp(0.0, 1.0);
      path
        ..lineTo(b.dx, b.dy)
        ..lineTo(b.dx + (c.dx - b.dx) * t, b.dy + (c.dy - b.dy) * t);
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_TickPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _Message extends StatelessWidget {
  const _Message({required this.text, required this.color, required this.icon});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 7, left: 2, right: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Padding(
              padding: const EdgeInsets.only(top: 1.5),
              child: Icon(icon, size: 14, color: color),
            ),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              text,
              style: AppTextStyles.bodySmall.copyWith(
                color: color,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Fill, border, focus rule and glow, in one pass.
class _FieldSurfacePainter extends CustomPainter {
  const _FieldSurfacePainter({
    required this.contrastFocus,
    required this.focus,
    required this.enabled,
    required this.hasError,
    required this.isComplete,
    required this.fill,
    required this.border,
    required this.errorColor,
    required this.successColor,
    required this.isDark,
    required this.radius,
  });

  final Color? contrastFocus;
  final double focus;
  final bool enabled;
  final bool hasError;
  final bool isComplete;
  final Color fill;
  final Color border;
  final Color errorColor;
  final Color successColor;
  final bool isDark;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    // Keep the full outline visible even over a translucent sign-in card.
    if (contrastFocus case final accent?) {
      final width = 1.5 + focus;
      canvas
        ..drawRRect(rrect, Paint()..color = fill)
        ..drawRRect(
          rrect.deflate(width / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = hasError
                ? errorColor
                : focus > 0
                ? accent
                : isComplete
                ? successColor
                : border,
        );
      return;
    }

    // The wash. Ported from LeonKohli's `ui-input-highlight`: the whole box
    // brightens on focus, not just its edge.
    final baseAlpha = enabled ? (isDark ? 0.55 : 0.72) : (isDark ? 0.25 : 0.45);
    canvas.drawRRect(
      rrect,
      Paint()..color = fill.withValues(alpha: baseAlpha + 0.16 * focus),
    );

    if (focus > 0.02 && !hasError) {
      // The focus glow. Kept well under the button's, so a focused field
      // never competes with the one control that is actually the way out.
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = AppColors.brand.withValues(alpha: 0.20 * focus)
          ..maskFilter = MaskFilter.blur(BlurStyle.outer, 10 * focus),
      );
    }

    final restingBorder = hasError
        ? errorColor
        : isComplete
        ? successColor.withValues(alpha: 0.55)
        : border.withValues(alpha: enabled ? 0.5 : 0.28);

    // 1.0, and the resting alpha pulled well down. At 1.2px in full border
    // colour the box read as a heavy outline rather than as a well, and with
    // six of them on the sign-up form the card turned into a stack of
    // rectangles. What separates a field from the card is mostly the fill;
    // the edge only has to finish it.
    canvas.drawRRect(
      rrect.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = restingBorder,
    );

    if (focus <= 0.01 || hasError) return;

    // The rule, growing outward from the centre of the bottom edge —
    // LeonKohli's `scaleX(0) → scaleX(1)` — painted in the brand gradient
    // rather than a flat colour, which is Lucaasbre's `border-image`.
    const inset = 14.0;
    final available = size.width - inset * 2;
    final width = available * focus;
    final centre = size.width / 2;
    final ruleRect = Rect.fromLTWH(
      centre - width / 2,
      size.height - 2.4,
      width,
      2.4,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(ruleRect, const Radius.circular(2)),
      Paint()
        ..shader = const LinearGradient(
          colors: [
            AppColors.gradientTop,
            AppColors.gradientMid,
            AppColors.gradientBottom,
          ],
        ).createShader(ruleRect),
    );
  }

  @override
  bool shouldRepaint(_FieldSurfacePainter oldDelegate) =>
      oldDelegate.contrastFocus != contrastFocus ||
      oldDelegate.focus != focus ||
      oldDelegate.enabled != enabled ||
      oldDelegate.hasError != hasError ||
      oldDelegate.isComplete != isComplete ||
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.isDark != isDark;
}
