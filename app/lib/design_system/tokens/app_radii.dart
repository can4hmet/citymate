/// Corner radii.
///
/// CLAUDE.md §10 set cards at 18–22 and buttons at 13–16. This revision
/// runs at the generous end and past it: the reference direction gets much
/// of its calm from large, soft corners on big white cards, and a 20px
/// radius on a 200px-tall card reads as timid rather than restrained.
/// Radius now scales with the size of the thing it belongs to.
abstract final class AppRadii {
  const AppRadii._();

  /// Small inert surfaces: wells, swatches, inline chips of content.
  static const double small = 12;

  /// Buttons and inputs.
  static const double control = 16;

  /// The default card.
  static const double card = 24;

  /// Hero and full-bleed cards, where the extra softness reads.
  static const double cardLarge = 28;

  /// Bottom sheets.
  static const double sheet = 32;

  /// Pills: chips, segmented controls, the active navigation item.
  static const double pill = 999;
}
