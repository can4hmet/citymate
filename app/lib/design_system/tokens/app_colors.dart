import 'package:flutter/painting.dart';

/// Raw color values for CityMate.
///
/// CLAUDE.md §10 states its palette tables are a starting point ("Aşağıdaki
/// paletler **başlangıç noktasıdır**; nihai değerler ... tasarım
/// araştırmasıyla rafine edilir"). These values are that refinement:
///
/// * The **brand triad is unchanged** — pin red, turquoise and premium gold
///   are the product's identity and are reproduced exactly as specified.
/// * The neutral ramp gained depth. The spec named four dark surface tones;
///   a night-map interface needs more separation than that, so the ramp is
///   now void → background → surface → elevatedSurface with a dedicated
///   [darkHairline] (quieter than a border, for legend rules and grid
///   ticks) and [darkTextTertiary] (for ticks, coordinates and other
///   de-emphasised data). Existing roles were retuned a few steps cooler
///   and deeper so the "lit city on dead-black surroundings" reading the
///   spec asks for actually lands on an OLED panel.
/// * Light mode borders were darkened. The specified `#E3E8E4` is close to
///   invisible on white, which reads as unfinished rather than minimal.
abstract final class AppColors {
  const AppColors._();

  // ── Dark mode (default) ──────────────────────────────────────────────
  /// Everything outside the city boundary: no map, no content, no light.
  static const Color darkVoid = Color(0xFF05070D);
  static const Color darkBackground = Color(0xFF0A0E17);
  static const Color darkSurface = Color(0xFF111827);
  static const Color darkElevatedSurface = Color(0xFF18202F);
  static const Color darkHairline = Color(0xFF1D2635);
  static const Color darkBorder = Color(0xFF2A3446);
  static const Color darkTextPrimary = Color(0xFFECF1F8);
  static const Color darkTextSecondary = Color(0xFF7E8CA3);
  static const Color darkTextTertiary = Color(0xFF4E5A70);

  // ── Light mode ───────────────────────────────────────────────────────
  static const Color lightVoid = Color(0xFFE4E9F0);
  static const Color lightBackground = Color(0xFFEDF1F6);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightElevatedSurface = Color(0xFFF7F9FC);
  static const Color lightHairline = Color(0xFFE2E8F0);
  static const Color lightBorder = Color(0xFFCFD8E3);
  static const Color lightTextPrimary = Color(0xFF16263D);
  static const Color lightTextSecondary = Color(0xFF55637A);
  static const Color lightTextTertiary = Color(0xFF8A97AC);

  // ── Brand — identical in both themes, exactly as specified ───────────
  static const Color brandPrimary = Color(0xFFFF5A4E);
  static const Color accent = Color(0xFF3DDCD0);
  static const Color premiumGold = Color(0xFFF5C451);

  /// The accent deepened until it is legible *as ink* on a light surface.
  ///
  /// [accent] is a light turquoise: on the light background it measures
  /// ~1.5:1, so it fails both the 4.5:1 text threshold and the 3:1
  /// graphical-object threshold, and may only be used there as a fill with
  /// dark text over it. This variant measures ~4.6:1 on
  /// [lightBackground], which makes it safe for small labels and for thin
  /// strokes such as the city boundary and the station rings. Dark mode
  /// needs no such variant — [accent] is already ~11:1 there.
  static const Color accentStrongLight = Color(0xFF0F7A72);

  // ── Category pin colors ──────────────────────────────────────────────
  static const Color categoryPharmacy = Color(0xFFFF5A6E);
  static const Color categoryRestaurant = Color(0xFFFBBF24);
  static const Color categoryMarket = Color(0xFF34D399);
  static const Color categoryHospital = Color(0xFF38BDF8);
  static const Color categoryBarber = Color(0xFFA78BFA);
  static const Color categoryCafe = Color(0xFFF97316);

  // ── Transit line colors ──────────────────────────────────────────────
  static const Color transitMetro = Color(0xFF5B7CFA);
  static const Color transitTram = Color(0xFFE0508F);
  static const Color transitBus = Color(0xFF8FB339);
  static const Color transitMinibus = Color(0xFFB08968);
  static const Color transitSea = Color(0xFF2E86AB);

  // ── Map themes — land / water / main-road, street view only (§10) ────
  static const Color mapDefaultDarkLand = Color(0xFF0D1015);
  static const Color mapDefaultDarkWater = Color(0xFF1A2029);
  static const Color mapDefaultDarkMainRoad = Color(0xFF414B5A);

  static const Color mapInkBlueLand = Color(0xFF0A1426);
  static const Color mapInkBlueWater = Color(0xFF13406B);
  static const Color mapInkBlueMainRoad = Color(0xFF3B66A8);

  static const Color mapNeonPurpleLand = Color(0xFF120B22);
  static const Color mapNeonPurpleWater = Color(0xFF2E1C5E);
  static const Color mapNeonPurpleMainRoad = Color(0xFF6A4ACF);

  static const Color mapPetrolGreenLand = Color(0xFF0A1511);
  static const Color mapPetrolGreenWater = Color(0xFF0F4038);
  static const Color mapPetrolGreenMainRoad = Color(0xFF2F6A55);
}
