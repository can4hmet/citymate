import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

enum AuthNoticeTone { error, success, info }

/// The message that appears above a form after a failed or completed
/// submit.
///
/// A block rather than a snackbar: a snackbar disappears while the user is
/// still reading, and one that reports "e-posta veya şifre hatalı" is the
/// single sentence they most need to keep looking at. It is also placed
/// above the fields, so a screen reader reaching the form has already read
/// the reason the last attempt failed.
class AuthNotice extends StatelessWidget {
  const AuthNotice({
    required this.message,
    super.key,
    this.tone = AuthNoticeTone.error,
  });

  final String message;
  final AuthNoticeTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final (accent, icon) = switch (tone) {
      AuthNoticeTone.error => (colors.error, AppIcons.emptyError),
      AuthNoticeTone.success => (colors.success, AppIcons.fieldValid),
      AuthNoticeTone.info => (colors.textSecondary, AppIcons.shield),
    };

    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.space2),
        decoration: BoxDecoration(
          color: colors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadii.control),
          // The tone is carried by a 3px edge, not by a tinted fill.
          // §10 keeps functional colour to the smallest area that still
          // reads, so an error does not repaint a third of the screen.
          border: Border(left: BorderSide(color: accent, width: 3)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: accent),
            const SizedBox(width: AppSpacing.space1 + AppSpacing.half),
            Expanded(
              child: Text(
                message,
                style: AppTextStyles.body.copyWith(
                  color: colors.textPrimary,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
