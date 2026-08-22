import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// A word or two that is tappable, and nothing else.
///
/// Material's [TextButton] is the obvious tool and it brings three things
/// this needs to not have: a 48×48 minimum tap target that turns a 21px line
/// of text into a two-line row, an ink splash that belongs to a different
/// design language, and a foreground colour resolved from a [ColorScheme]
/// this product does not use. Argue all three down and what is left is a
/// [GestureDetector] with a [Text] in it, which is this.
///
/// It still clears the 44×44 floor §1.6 requires — the padding is inside the
/// tap target rather than around it, so the text can sit on a label's line
/// without making the line taller.
///
/// Pressing dims rather than splashing. On a translucent card a splash has
/// no surface to spread across and reads as a smear; opacity reads as the
/// word being pushed.
class TextLink extends StatefulWidget {
  const TextLink({
    required this.label,
    required this.onPressed,
    super.key,
    this.alignment = Alignment.center,
    this.tone,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Where the label sits inside its 44px-tall target. Right for a control
  /// on a field's label line, centre for one on its own row.
  final Alignment alignment;

  /// Overrides the brand colour. Used by the destructive links, which must
  /// not read as ordinary navigation.
  final Color? tone;

  @override
  State<TextLink> createState() => _TextLinkState();
}

class _TextLinkState extends State<TextLink> {
  bool _held = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final enabled = widget.onPressed != null;
    final color = enabled ? (widget.tone ?? colors.brand) : colors.textTertiary;

    return Semantics(
      button: true,
      enabled: enabled,
      container: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _held = true) : null,
        onTapUp: (_) => setState(() => _held = false),
        onTapCancel: () => setState(() => _held = false),
        onTap: widget.onPressed,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          alignment: widget.alignment,
          child: AnimatedOpacity(
            opacity: _held ? 0.55 : 1,
            duration: const Duration(milliseconds: 120),
            child: Text(
              widget.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall
                  .weighted(FontWeight.w700)
                  .copyWith(color: color),
            ),
          ),
        ),
      ),
    );
  }
}
