import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

enum FlashTone { error, success, info }

/// The message that appears above a form after a failed or completed
/// submit.
///
/// **A block, not a snackbar.** A snackbar disappears while the user is
/// still reading it, and "e-posta veya şifre hatalı" is the one sentence
/// they most need to keep looking at. Sitting above the fields also means a
/// screen reader reaching the form has already read why the last attempt
/// failed.
///
/// **The tone is an edge, not a fill.** §10 keeps functional colour to the
/// smallest area that still reads, so a failed sign-in does not repaint a
/// third of the card. What carries the tone is a 3px bar down the left and
/// the icon; the body of the notice stays the same quiet fill every other
/// surface in the card uses.
///
/// It slides down into place from behind the field above it rather than
/// fading in. A fade is what an interface does when it has nothing to say
/// about where something came from; this came from the submit that just
/// failed, and it should look like it arrived.
class FlashNotice extends StatelessWidget {
  const FlashNotice({
    required this.message,
    super.key,
    this.tone = FlashTone.error,
    this.action,
  });

  final String message;
  final FlashTone tone;

  /// An optional way out, on its own line under the message. Used by the
  /// one failure that has a working answer — "this address already has an
  /// account" — where leaving the sentence to be read and acted on by hand
  /// is a worse screen than offering the door.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (accent, icon) = switch (tone) {
      FlashTone.error => (colors.error, AppIcons.emptyError),
      FlashTone.success => (colors.success, AppIcons.fieldValid),
      FlashTone.info => (colors.textSecondary, AppIcons.shield),
    };

    return Semantics(
      liveRegion: true,
      container: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
        builder: (context, t, child) => Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, (1 - t) * -10),
            child: child,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.surfaceMuted.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(14),
            border: Border(left: BorderSide(color: accent, width: 3)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(icon, size: 17, color: accent),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        message,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: colors.textPrimary,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
                if (action != null) ...[
                  const SizedBox(height: 12),
                  action!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
