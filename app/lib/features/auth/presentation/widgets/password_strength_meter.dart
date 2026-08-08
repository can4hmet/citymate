import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:flutter/material.dart';

/// The live password checklist §1.11 asks for.
///
/// Shows the rules *before* they are broken, as a list of things to reach
/// rather than errors to fix. A password field that stays silent until
/// submit and then says "too weak" makes the user guess what the rule was.
///
/// The bar is not a strength score. It counts how many of the three rules
/// pass — claiming to measure entropy from a regex would be a lie the user
/// might act on.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rules = PasswordPolicy.rulesFor(password);
    final satisfied = rules.where((r) => r.isSatisfied).length;
    final isEmpty = password.isEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            for (var i = 0; i < rules.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.half),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  height: 4,
                  decoration: BoxDecoration(
                    // Amber while it is on the way, green once every rule
                    // passes. Functional colour, not decoration: §10 allows
                    // exactly three of these and this is one of them —
                    // "you are not there yet" and "you are" are states the
                    // user needs to tell apart at a glance.
                    color: isEmpty || i >= satisfied
                        ? colors.hairline
                        : satisfied == rules.length
                        ? colors.success
                        : colors.premiumGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.space1 + AppSpacing.half),
        // Announced as one block so a screen reader reads the whole
        // checklist rather than re-announcing on every keystroke.
        Semantics(
          container: true,
          label: 'Şifre kuralları',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final rule in rules)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.half),
                  child: Row(
                    children: [
                      Icon(
                        rule.isSatisfied
                            ? AppIcons.fieldValid
                            : AppIcons.ruleUnmet,
                        size: 14,
                        color: rule.isSatisfied
                            ? colors.success
                            : colors.textTertiary,
                      ),
                      const SizedBox(width: AppSpacing.space1),
                      Expanded(
                        child: Text(
                          rule.label,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: rule.isSatisfied
                                ? colors.textSecondary
                                : colors.textTertiary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
