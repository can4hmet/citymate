import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:flutter/material.dart';

/// The shell every auth screen sits in.
///
/// It exists to make three things impossible to get wrong per screen:
///
/// * **Keyboard.** The body scrolls and the bottom padding tracks
///   `viewInsets`, so a focused field is never left under the keyboard
///   (§1.6 item 7). Sign-up has six fields on a 5" phone — this is not
///   hypothetical.
/// * **Line length.** Content is capped at 420 logical pixels and centred,
///   so a form on a tablet does not stretch into a single unreadable line.
/// * **Escape.** Every auth screen can be left. A screen you can enter and
///   not leave is the most common way an auth flow traps someone.
class AuthScaffold extends StatelessWidget {
  const AuthScaffold({
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.onBack,
    this.footer,
  });

  final String title;

  /// One plain sentence saying what this screen is for. Auth screens are
  /// where people are most likely to be unsure, and a title alone rarely
  /// answers "what happens if I do this".
  final String subtitle;

  final List<Widget> children;

  /// Null means "use the normal back behaviour". Screens that need to
  /// leave the auth flow entirely — verify-email, opened straight from a
  /// deep link with nothing to pop — pass their own.
  final VoidCallback? onBack;

  /// Pinned under the scroll area, above the keyboard. Holds the
  /// switch-flow link ("Hesabın yok mu? Kayıt ol") so it stays reachable
  /// without scrolling past the form.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space1,
                  vertical: AppSpacing.space1,
                ),
                child: IconButton(
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  icon: const Icon(AppIcons.back),
                  color: colors.textSecondary,
                  tooltip: 'Geri',
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.space3,
                  AppSpacing.space1,
                  AppSpacing.space3,
                  AppSpacing.space4 + bottomInset,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          title,
                          style: AppTextStyles.heading.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        Text(
                          subtitle,
                          style: AppTextStyles.body.copyWith(
                            color: colors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space3,
                  0,
                  AppSpacing.space3,
                  AppSpacing.space2,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: footer,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
