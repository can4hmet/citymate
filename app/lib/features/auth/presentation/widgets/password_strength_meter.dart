import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_spacing.dart';
import 'package:citymate/design_system/tokens/app_text_styles.dart';
import 'package:citymate/features/auth/domain/password_policy.dart';
import 'package:flutter/material.dart';

/// The live password feedback §1.11 asks for, in one bar and one line.
///
/// **It used to be a three-row checklist**, every rule spelled out in full
/// at all times with its own icon. That is the pattern everyone reaches
/// for and it has two problems: it is a hundred pixels of permanent
/// furniture on the screen with the most friction in the product, and once
/// a user has satisfied two of the three rules it is still telling them
/// about all three. Two thirds of it is always redundant.
///
/// What replaced it says the same things at the same moments in a single
/// line: the requirement while the field is empty, only what is still
/// missing once they start typing, and a confirmation when they are done.
/// Nothing is hidden that a user needs — the rule they have not met is
/// always named — and nothing is repeated back to them once they have met
/// it.
///
/// The bar is not a strength score. It counts how many of the three rules
/// pass; claiming to measure entropy from a regex would be a lie the user
/// might act on.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final rules = PasswordPolicy.rulesFor(password);
    final satisfied = rules.where((rule) => rule.isSatisfied).length;
    final isEmpty = password.isEmpty;
    final isDone = satisfied == rules.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < rules.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.half),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOut,
                  height: 3,
                  decoration: BoxDecoration(
                    // Amber on the way, green once every rule passes.
                    // Functional colour, not decoration: §10 allows exactly
                    // three of these and this is one — "not yet" and "yes"
                    // are states the user has to tell apart at a glance.
                    color: isEmpty || i >= satisfied
                        ? colors.hairline
                        : isDone
                        ? colors.success
                        : colors.premiumGold,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.half + 2),
        // One line, and it is always there: a line that appears and
        // disappears would shift every control below it on each keystroke.
        // Announced as a live region so a screen reader reports a change of
        // state without re-reading the field on every character.
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              if (isDone) ...[
                Icon(AppIcons.fieldValid, size: 14, color: colors.success),
                const SizedBox(width: AppSpacing.half),
              ],
              Expanded(
                child: Text(
                  PasswordPolicy.hintFor(password),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDone ? colors.success : colors.textTertiary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
