import 'package:flutter/material.dart';

/// Themed [AppBar] replacement — first real screen chrome used from day
/// one. Delegates most styling to [AppBarTheme] (set in AppTheme) so this
/// stays a thin, semantic wrapper rather than a second source of truth.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({required this.title, super.key, this.actions, this.leading});

  final String title;
  final List<Widget>? actions;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(title: Text(title), actions: actions, leading: leading);
  }
}
