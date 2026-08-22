import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The line at the foot of an auth screen that points at the other one.
///
/// A [Wrap] rather than a [Row], and that is the whole reason this is a
/// widget instead of two lines at each call site. "Zaten hesabınız var mı?"
/// beside a button reading "Giriş yapın" is 260 logical pixels of text at
/// the default scale; on a 320px screen at the third notch of the Android
/// font slider it is wider than the screen, and a Row answers that by
/// overflowing. A Wrap puts the button on its own line instead, still
/// centred, still one tap.
class AuthSwitchLink extends StatelessWidget {
  const AuthSwitchLink({
    required this.question,
    required this.action,
    required this.onPressed,
    super.key,
  });

  /// The half that is not tappable. Kept out of the button on purpose: a
  /// whole sentence rendered as a link gives no clue which part of it is
  /// the action.
  final String question;

  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          question,
          style: AppTextStyles.bodySmall.copyWith(color: colors.textSecondary),
        ),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: colors.brand,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: const Size(44, 44),
            textStyle: AppTextStyles.bodySmall.weighted(FontWeight.w800),
          ),
          child: Text(action),
        ),
      ],
    );
  }
}
