import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:flutter/material.dart';

enum AppEmptyStateVariant { empty, error, offline, noResults, noPermission }

extension on AppEmptyStateVariant {
  IconData get icon => switch (this) {
    AppEmptyStateVariant.empty => AppIcons.emptyGeneric,
    AppEmptyStateVariant.error => AppIcons.emptyError,
    AppEmptyStateVariant.offline => AppIcons.emptyOffline,
    AppEmptyStateVariant.noResults => AppIcons.emptyNoResults,
    AppEmptyStateVariant.noPermission => AppIcons.emptyNoPermission,
  };
}

/// One component covering four of the CLAUDE.md §1.6 "bitti tanımı" state
/// requirements at once (empty/error/offline/permission-denied), since none
/// of them have a real feature behind them yet in this increment.
///
/// [illustration] is an optional slot for a future Lottie/Rive asset —
/// left unset here since no sourced illustration exists yet; falls back to
/// a themed [AppIcons] glyph.
class AppEmptyState extends StatelessWidget {
  const AppEmptyState({
    required this.variant,
    required this.title,
    super.key,
    this.message,
    this.actionLabel,
    this.onAction,
    this.illustration,
  });

  final AppEmptyStateVariant variant;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? illustration;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.space4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          illustration ??
              Icon(variant.icon, size: 48, color: colors.textSecondary),
          const SizedBox(height: AppSpacing.space2),
          Text(
            title,
            textAlign: TextAlign.center,
            style: typography.heading.copyWith(color: colors.textPrimary),
          ),
          if (message != null) ...[
            const SizedBox(height: AppSpacing.space1),
            Text(
              message!,
              textAlign: TextAlign.center,
              style: typography.body.copyWith(color: colors.textSecondary),
            ),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.space3),
            AppButton(label: actionLabel!, onPressed: onAction),
          ],
        ],
      ),
    );
  }
}
