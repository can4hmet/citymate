import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/settings/presentation/widgets/settings_group.dart';
import 'package:flutter/material.dart';

/// Pending features have a single section label, never a row of pretend
/// switches. Their detail sheets explain what is available today.
class SettingsInfo extends StatelessWidget {
  const SettingsInfo(this.label, this.body, {this.value, super.key});
  final String label;
  final String body;
  final String? value;

  @override
  Widget build(BuildContext context) => SettingsRow(
    label: label,
    value: value,
    onTap: () => showSettingsInfo(context, label, body),
  );
}

Future<void> showSettingsInfo(
  BuildContext context,
  String title,
  String body,
) => showAppBottomSheet<void>(
  context: context,
  builder: (context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.space2),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: AppTextStyles.body
                .weighted(FontWeight.w800)
                .copyWith(
                  color: context.colors.textPrimary,
                  fontSize: 21,
                  letterSpacing: -.6,
                ),
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        Text(
          body,
          style: AppTextStyles.body.copyWith(color: context.colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.space2),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Anladım'),
          ),
        ),
      ],
    ),
  ),
);
