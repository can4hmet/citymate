import 'package:citymate/design_system/components/controls/strength_ladder.dart';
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
///
/// The drawing lives in [StrengthLadder]. This widget is the half that
/// knows about [PasswordPolicy]; the ladder is the half that knows how to
/// paint three segments of a gradient, and neither needs the other's
/// vocabulary.
class PasswordStrengthMeter extends StatelessWidget {
  const PasswordStrengthMeter({required this.password, super.key});

  final String password;

  @override
  Widget build(BuildContext context) {
    final rules = PasswordPolicy.rulesFor(password);
    return StrengthLadder(
      satisfied: password.isEmpty
          ? 0
          : rules.where((rule) => rule.isSatisfied).length,
      total: rules.length,
      message: PasswordPolicy.hintFor(password),
    );
  }
}
