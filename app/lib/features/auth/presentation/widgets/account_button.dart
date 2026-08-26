import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The way into settings — and so into the account — from wherever the
/// app happens to open.
///
/// It is one icon, and it has to exist on every screen that can be a
/// landing place. `/ayarlar` is guarded, so a guest tapping it is sent to
/// sign-in and returned here afterwards — which makes this the whole
/// sign-in entry point for a visitor as well as the account door for
/// someone who already has one. Losing it from a screen loses both.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key, this.colour});

  /// Overridden where this sits on a coloured surface rather than a
  /// neutral one.
  final Color? colour;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () => context.push(AppRoutes.settings),
      icon: const Icon(AppIcons.person),
      color: colour ?? context.colors.textSecondary,
      tooltip: 'Ayarlar',
    );
  }
}
