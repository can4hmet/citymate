import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_radii.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/app_user.dart';
import 'package:flutter/material.dart';

/// Personal or business account, chosen at sign-up.
///
/// Two cards rather than a dropdown or a switch: the choice changes which
/// half of the product the user gets, so it deserves to state what each
/// option means instead of making them infer it from a label.
///
/// Selection is shown by border weight and fill, not by colour — §10 keeps
/// the interface monochrome, and a selected state that depends on a hue
/// would be the first crack in that.
class AccountTypeSelector extends StatelessWidget {
  const AccountTypeSelector({
    required this.value,
    required this.onChanged,
    super.key,
    this.enabled = true,
  });

  final AccountType value;
  final ValueChanged<AccountType> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'HESAP TÜRÜ',
          style: AppTextStyles.labelSmall.copyWith(
            color: context.colors.textTertiary,
          ),
        ),
        const SizedBox(height: AppSpacing.space1),
        Row(
          children: [
            Expanded(
              child: _AccountTypeCard(
                icon: AppIcons.person,
                title: 'Kişisel',
                description: 'Keşfet, yorum yap, randevu al',
                isSelected: value == AccountType.user,
                enabled: enabled,
                onTap: () => onChanged(AccountType.user),
              ),
            ),
            const SizedBox(width: AppSpacing.space1),
            Expanded(
              child: _AccountTypeCard(
                icon: AppIcons.business,
                title: 'İşletme',
                description: 'Menünü ve randevularını yönet',
                isSelected: value == AccountType.business,
                enabled: enabled,
                onTap: () => onChanged(AccountType.business),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountTypeCard extends StatelessWidget {
  const _AccountTypeCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.isSelected,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final bool isSelected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      selected: isSelected,
      enabled: enabled,
      label: '$title. $description',
      excludeSemantics: true,
      child: Material(
        color: isSelected ? colors.surfaceMuted : colors.surface,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(AppRadii.control),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            // 44px minimum touch target is exceeded many times over here,
            // but the constraint is stated so a future trim cannot quietly
            // drop below it.
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.all(AppSpacing.space2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.control),
              border: Border.all(
                color: isSelected ? colors.brand : colors.border,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: isSelected ? colors.textPrimary : colors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.space1),
                Text(
                  title,
                  style: AppTextStyles.body.copyWith(
                    color: colors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                const SizedBox(height: AppSpacing.half),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: colors.textTertiary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
