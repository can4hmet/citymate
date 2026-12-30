import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/components/backdrop/auth_backdrop.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_entrance.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> openSettingsPage(BuildContext context, Widget page) {
  FocusScope.of(context).unfocus();
  return Navigator.of(context).push<void>(
    context.reducedMotion
        ? PageRouteBuilder<void>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => page,
          )
        : MaterialPageRoute<void>(builder: (_) => page),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    required this.children,
    this.title,
    this.action,
    this.emblem,
    this.onBack,
    super.key,
  });

  final String? title;
  final VoidCallback? onBack;
  final Widget? action;
  final Widget? emblem;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: colors.background,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Keep the sign-in screen's blue light near the header. Fade
            // back to the reading surface below, with no backdrop blur.
            ExcludeSemantics(
              child: AuthBackdrop(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0, .48, 1],
                      colors: [
                        colors.background.withValues(alpha: 0),
                        colors.background.withValues(alpha: .84),
                        colors.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  SettingsHeader(
                    title: title,
                    action: action,
                    onBack: onBack,
                    emblem: emblem,
                  ),
                  Expanded(
                    child: SettingsEntrance(
                      child: SingleChildScrollView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: EdgeInsets.fromLTRB(
                          settingsInset,
                          title == null ? AppSpacing.half : AppSpacing.space2,
                          settingsInset,
                          AppSpacing.space3,
                        ),
                        child: Column(
                          spacing: AppSpacing.space2,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
