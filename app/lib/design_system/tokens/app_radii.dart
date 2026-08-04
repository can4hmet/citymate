/// Corner-radius scale (CLAUDE.md §10: kartlar 18–22px, butonlar 13–16px,
/// çipler tam yuvarlak).
abstract final class AppRadii {
  const AppRadii._();
  static const double card = 20;
  static const double cardLarge = 22;
  static const double button = 14;
  static const double textField = 14;
  static const double chip = 999;

  /// Not literally specified in the spec — extrapolated to sit visually
  /// above [cardLarge] for a bottom sheet's larger surface.
  static const double sheet = 28;
}
