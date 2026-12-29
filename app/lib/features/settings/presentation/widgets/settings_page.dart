import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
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
    this.onBack,
    super.key,
  });

  final String? title;
  final VoidCallback? onBack;
  final Widget? action;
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
        body: SafeArea(
          child: Column(
            children: [
              SettingsHeader(title: title, action: action, onBack: onBack),
              Expanded(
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
            ],
          ),
        ),
      ),
    );
  }
}
