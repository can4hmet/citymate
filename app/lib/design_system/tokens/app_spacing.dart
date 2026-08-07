/// Spacing scale, in multiples of 8 (CLAUDE.md §10: "Boşluk düzeni: 8'in
/// katları"), with a single documented 4 for icon-to-label micro-gaps —
/// the same exception Material's own 8pt grid makes.
///
/// [space5] and [space6] exist because the reference direction earns its
/// calm mostly through air: cards breathe at 20–24 inside and sections part
/// at 32–40. Reaching for a large step should be as easy as reaching for a
/// small one, or the layout quietly compresses.
abstract final class AppSpacing {
  const AppSpacing._();

  static const double half = 4;
  static const double space1 = 8;
  static const double space2 = 16;

  /// The default padding inside a card.
  static const double space3 = 24;

  /// Between sections.
  static const double space4 = 32;
  static const double space5 = 40;
  static const double space6 = 48;
}
