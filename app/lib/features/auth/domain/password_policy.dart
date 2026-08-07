import 'package:flutter/foundation.dart';

/// One rule the password has to satisfy, and whether it currently does.
@immutable
class PasswordRule {
  const PasswordRule({
    required this.label,
    required this.isSatisfied,
  });

  /// Shown to the user, so it is phrased as the requirement itself
  /// ("En az 8 karakter"), not as a complaint about the current value.
  final String label;
  final bool isSatisfied;
}

/// The password rules, in one place.
///
/// §1.11 asks for the rules to be shown live as the user types, which only
/// works if the check that drives the checklist and the check that blocks
/// the submit button are the same code. They are: [rulesFor] produces the
/// list, and [isAcceptable] is true exactly when every rule in that list
/// passes.
///
/// This is the client half only. Supabase enforces its own policy, and a
/// weak_password error coming back is handled rather than assumed away —
/// the point of doing it here is instant feedback, never authority.
abstract final class PasswordPolicy {
  const PasswordPolicy._();

  static const int minLength = 8;

  /// Turkish letters are included deliberately. `[A-Za-z]` alone would
  /// reject "çğıöşü" and tell a Turkish speaker their password contains no
  /// letters, which is both wrong and insulting.
  static final RegExp _letter = RegExp('[A-Za-zÇĞİıÖŞÜçğöşü]');
  static final RegExp _digit = RegExp('[0-9]');

  static List<PasswordRule> rulesFor(String password) => [
    PasswordRule(
      label: 'En az $minLength karakter',
      isSatisfied: password.length >= minLength,
    ),
    PasswordRule(
      label: 'En az bir harf',
      isSatisfied: _letter.hasMatch(password),
    ),
    PasswordRule(
      label: 'En az bir rakam',
      isSatisfied: _digit.hasMatch(password),
    ),
  ];

  static bool isAcceptable(String password) =>
      rulesFor(password).every((rule) => rule.isSatisfied);

  /// How many rules pass, for the strength bar. Not a security measure —
  /// a progress indication, so the field does not feel like a wall.
  static int satisfiedCount(String password) =>
      rulesFor(password).where((rule) => rule.isSatisfied).length;

  static int get ruleCount => rulesFor('').length;
}
