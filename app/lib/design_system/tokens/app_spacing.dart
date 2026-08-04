/// Spacing scale in strict multiples of 8 (CLAUDE.md §10: "Boşluk düzeni:
/// 8'in katları"), with one deliberate exception at 4 for icon-to-label
/// micro-gaps — consistent with how Material's own 8pt grid uses 4dp as its
/// base unit.
abstract final class AppSpacing {
  const AppSpacing._();
  static const double half = 4;
  static const double space1 = 8;
  static const double space2 = 16;
  static const double space3 = 24;
  static const double space4 = 32;
  static const double space5 = 40;
  static const double space6 = 48;
}
