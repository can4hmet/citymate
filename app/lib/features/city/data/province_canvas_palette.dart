import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// One drifting pool of light on the picker's sheet.
///
/// Not a blur filter and not a `saveLayer`: a radial gradient whose alpha
/// runs to zero at its own edge, which is what makes four of them read as
/// one continuous field instead of four discs. It costs about as much as a
/// gradient fill, which is what §1.9 allows for something painting behind a
/// map.
@immutable
class AuroraPool {
  const AuroraPool({
    required this.colour,
    required this.origin,
    required this.radius,
    required this.speed,
    required this.sweep,
    required this.opacity,
  });

  final Color colour;

  /// Where it sits when it is not wandering, as a fraction of the canvas.
  final Offset origin;

  /// As a fraction of the canvas's longest side.
  final double radius;

  /// Circuits per pass. Deliberately non-repeating between pools, so the
  /// four never return to the same arrangement.
  final double speed;

  /// How far it wanders from [origin], as a fraction of the canvas.
  final Offset sweep;

  final double opacity;
}

/// Every colour the city picker's canvas is drawn in, per theme.
///
/// **Both themes are first-class.** §2's "island on a dark ground" is about
/// *separation*, not about the colour: what has to hold is that the country
/// and the sheet under it never blend, and that the country is the lit
/// thing. A light app opening a black map is the same failure as a dark app
/// opening a white one.
///
/// **Every province is drawn identically.** Which ones are open is said in
/// words, by the card and by the list. Colour here means exactly one thing —
/// *this is the one you just touched* (§4).
@immutable
class ProvinceCanvasPalette {
  const ProvinceCanvasPalette({
    required this.ground,
    required this.pools,
    required this.land,
    required this.landEdge,
    required this.shadow,
    required this.selectionTop,
    required this.selectionBottom,
    required this.selectedEdge,
    required this.labelInk,
    required this.labelHalo,
    required this.selectionInk,
    required this.selectionHalo,
    required this.dust,
    required this.dustGlow,
  });

  /// The night sheet: the country a clear step out of it, and the brand's
  /// own hues moving underneath rather than a flat black rectangle.
  ///
  /// The pools run cyan through blue to indigo with one teal, which is the
  /// mark's own sweep and nothing else. §10 is explicit that colour outside
  /// the brand, the categories and the transit lines is not decoration, and
  /// a picker lit in four unrelated hues would be a wallpaper.
  factory ProvinceCanvasPalette.dark() => const ProvinceCanvasPalette(
    ground: Color(0xFF040912),
    pools: [
      AuroraPool(
        colour: Color(0xFF1C7DEE),
        origin: Offset(0.16, 0.14),
        radius: 0.82,
        speed: 1.6,
        sweep: Offset(0.24, 0.16),
        opacity: 0.40,
      ),
      AuroraPool(
        colour: Color(0xFF6B45D6),
        origin: Offset(0.88, 0.30),
        radius: 0.70,
        speed: 1.1,
        sweep: Offset(0.22, 0.20),
        opacity: 0.34,
      ),
      AuroraPool(
        colour: Color(0xFF0F8FA8),
        origin: Offset(0.20, 0.86),
        radius: 0.66,
        speed: 1.9,
        sweep: Offset(0.26, 0.16),
        opacity: 0.30,
      ),
      AuroraPool(
        colour: Color(0xFF54ACF4),
        origin: Offset(0.82, 0.82),
        radius: 0.58,
        speed: 0.8,
        sweep: Offset(0.20, 0.22),
        opacity: 0.24,
      ),
    ],
    land: Color(0xFF39455A),
    landEdge: Color(0xFF7B8AA1),
    shadow: Color(0xFF010409),
    selectionTop: Color(0xFF54ACF4),
    selectionBottom: Color(0xFF2043CD),
    selectedEdge: Color(0xFFF3F6FB),
    labelInk: Color(0xFFF0F4FA),
    labelHalo: Color(0xC7080D18),
    selectionInk: Color(0xFFFFFFFF),
    selectionHalo: Color(0xCC0B2A72),
    dust: Color(0x4D8FC7F5),
    dustGlow: Color(0x1F1C7DEE),
  );

  /// The paper sheet: the country white on top of it.
  ///
  /// The sheet is the darker of the two here, which is the mirror of the
  /// dark theme rather than a different idea — white land on near-white
  /// ground is not a map, it is a blank page with hairlines on it.
  factory ProvinceCanvasPalette.light() => const ProvinceCanvasPalette(
    ground: Color(0xFFBFCDE2),
    pools: [
      AuroraPool(
        colour: Color(0xFF6FC6F2),
        origin: Offset(0.14, 0.12),
        radius: 0.86,
        speed: 1.6,
        sweep: Offset(0.24, 0.16),
        opacity: 0.62,
      ),
      AuroraPool(
        colour: Color(0xFFAEB4F2),
        origin: Offset(0.90, 0.28),
        radius: 0.72,
        speed: 1.1,
        sweep: Offset(0.22, 0.20),
        opacity: 0.52,
      ),
      AuroraPool(
        colour: Color(0xFF7FD6CE),
        origin: Offset(0.18, 0.88),
        radius: 0.64,
        speed: 1.9,
        sweep: Offset(0.26, 0.16),
        opacity: 0.44,
      ),
      AuroraPool(
        colour: Color(0xFF8FB6F7),
        origin: Offset(0.84, 0.84),
        radius: 0.60,
        speed: 0.8,
        sweep: Offset(0.20, 0.22),
        opacity: 0.46,
      ),
    ],
    land: Color(0xFFFCFDFF),
    landEdge: Color(0xFF93A2B8),
    shadow: Color(0xFF7A8BA8),
    selectionTop: Color(0xFF54ACF4),
    selectionBottom: Color(0xFF2043CD),
    selectedEdge: Color(0xFFFFFFFF),
    labelInk: Color(0xFF1B2942),
    labelHalo: Color(0xE8FFFFFF),
    // White on the brand fill, with a deep brand halo under it. This is the
    // half that was missing: the selected province turned a strong colour
    // and its own name stayed in map ink, so the two ran together and the
    // one province you had just touched became the one you could not read.
    selectionInk: Color(0xFFFFFFFF),
    selectionHalo: Color(0xB3103A8F),
    dust: Color(0x422F6FB5),
    dustGlow: Color(0x141C7DEE),
  );

  factory ProvinceCanvasPalette.of(Brightness brightness) =>
      brightness == Brightness.dark
      ? ProvinceCanvasPalette.dark()
      : ProvinceCanvasPalette.light();

  /// Outside the country: no map, only the app's own sheet (§2).
  final Color ground;

  /// The light moving across it.
  final List<AuroraPool> pools;

  /// Every province, open or not.
  final Color land;

  /// Between two provinces.
  final Color landEdge;

  /// What the country casts on the sheet.
  final Color shadow;

  /// The province under the finger, filled with the brand's own gradient —
  /// the one place on this screen where colour is allowed to mean something.
  final Color selectionTop;
  final Color selectionBottom;
  final Color selectedEdge;

  /// Names, and what they sit in.
  final Color labelInk;
  final Color labelHalo;

  /// The same, over the selected province's fill.
  final Color selectionInk;
  final Color selectionHalo;

  /// The lit points printed across the sheet.
  final Color dust;
  final Color dustGlow;

  @override
  bool operator ==(Object other) =>
      other is ProvinceCanvasPalette &&
      other.ground == ground &&
      other.land == land &&
      other.landEdge == landEdge &&
      other.shadow == shadow &&
      other.selectionTop == selectionTop &&
      other.selectionBottom == selectionBottom &&
      other.selectedEdge == selectedEdge &&
      other.labelInk == labelInk &&
      other.labelHalo == labelHalo &&
      other.selectionInk == selectionInk &&
      other.selectionHalo == selectionHalo &&
      other.dust == dust &&
      other.dustGlow == dustGlow;

  @override
  int get hashCode => Object.hash(
    ground,
    land,
    landEdge,
    shadow,
    selectionTop,
    selectionBottom,
    selectedEdge,
    labelInk,
    labelHalo,
    selectionInk,
    selectionHalo,
    dust,
    dustGlow,
  );
}
