import 'package:flutter/painting.dart';

/// CityMate's palette: one navy, and colour only where colour is data.
///
/// The earlier palette was systematic but crowded — six category hues, five
/// transit hues and a three-colour brand meant fourteen colours competing in
/// the interface. Rigour is not the same as restraint. This revision keeps
/// the rigour and adds the restraint:
///
/// * **The interface is monochrome.** Every surface, rule and label is the
///   same navy hue (258°) at a different lightness. The brand is that navy
///   too, so there is no accent colour in the chrome at all. The old
///   turquoise is gone entirely; it was the most decorative value in the
///   system and served no job a shade of navy could not.
/// * **Colour is data, never decoration.** Category and transit colours are
///   still derived and still uniform within their family, but they appear
///   only where they carry meaning — a pin on the map, a filter chip. They
///   never tint a card, a button, a header or an icon badge.
/// * **Three functional colours, one job each.** The premium golds mark a paid
///   feature, [errorLight]/[errorDark] mark a failure, [successLight]/
///   [successDark] mark a confirmation. None of them may be used for
///   emphasis or flourish.
///
/// The two themes are inverses rather than variations. In light mode the
/// emphasis block is dark navy on a pale ground; in dark mode it is a pale
/// block on a navy ground. [lightBrand] and [darkBrand] are that block, and
/// each pairs with its own `onBrand` foreground.
///
/// Values are computed in OKLCH, which is perceptually uniform, so the
/// lightness steps look evenly spaced rather than merely being evenly
/// numbered. See `tools/palette/` for the derivation.
abstract final class AppColors {
  const AppColors._();

  // ── Light — the reference reading: pale ground, white cards, navy ink ──
  static const Color lightVoid = Color(0xFFE3E8EF);
  static const Color lightBackground = Color(0xFFF0F4F9); // L 0.965
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFE0E8F4); // pale fills
  static const Color lightHairline = Color(0xFFD8DEE7);
  static const Color lightBorder = Color(0xFFC7CEDA);
  static const Color lightTextTertiary = Color(0xFF7C8797); // 3.30:1
  static const Color lightTextSecondary = Color(0xFF586679); // 5.29:1
  static const Color lightTextPrimary = Color(0xFF122136); // 14.66:1

  /// The emphasis block in light mode: deep navy carrying white text.
  static const Color lightBrand = Color(0xFF12233C); // 15.77:1 under white
  static const Color lightOnBrand = Color(0xFFFFFFFF);

  // ── Dark — the inverse: navy ground, pale emphasis ────────────────────
  static const Color darkVoid = Color(0xFF030711);
  static const Color darkBackground = Color(0xFF09111D); // L 0.175
  static const Color darkSurface = Color(0xFF131C2A);
  static const Color darkSurfaceMuted = Color(0xFF1F2937);
  static const Color darkHairline = Color(0xFF28313E);
  static const Color darkBorder = Color(0xFF384250);
  static const Color darkTextTertiary = Color(0xFF6B7584); // 4.06:1
  static const Color darkTextSecondary = Color(0xFF99A2B0); // 7.34:1
  static const Color darkTextPrimary = Color(0xFFF2F5FB); // 17.33:1

  /// The emphasis block in dark mode: a pale panel carrying navy text —
  /// the exact inversion of [lightBrand].
  static const Color darkBrand = Color(0xFFE9EDF4); // 13.43:1 under navy
  static const Color darkOnBrand = Color(0xFF12233C);

  // ── Functional — one job each, never decorative ───────────────────────
  /// Marks a paid feature and nothing else (CLAUDE.md §10). Two
  /// lightnesses, because a gold bright enough to read on navy measures
  /// only 1.8:1 on the pale ground and the lock would vanish.
  static const Color premiumGoldDark = Color(0xFFD6B35A); // 9.42:1 on dark
  static const Color premiumGoldLight = Color(0xFF97750D); // 3.91:1 on light

  static const Color errorLight = Color(0xFFAF3C3A); // 5.39:1 on light
  static const Color errorDark = Color(0xFFE97871); // 6.66:1 on dark
  static const Color successLight = Color(0xFF397949); // 4.75:1 on light
  static const Color successDark = Color(0xFF78B685); // 7.96:1 on dark

  // ── Category pins — map data only, never interface chrome ─────────────
  // Uniform L/C within the family so no category outshouts another; hues
  // ≥40° apart so six pins stay tellable apart. Chroma dropped from 0.115
  // to 0.088 in this revision: these now sit beside a monochrome interface
  // and no longer need to compete with it.
  static const Color categoryPharmacy = Color(0xFFC98BA8); // H 350
  static const Color categoryCafe = Color(0xFFC9926B); // H 58
  static const Color categoryRestaurant = Color(0xFF9CA766); // H 118
  static const Color categoryMarket = Color(0xFF6DAF8B); // H 158
  static const Color categoryHospital = Color(0xFF64A7CD); // H 235
  static const Color categoryBarber = Color(0xFF9D95D2); // H 290

  static const Color categoryPharmacyLight = Color(0xFF975A77);
  static const Color categoryCafeLight = Color(0xFF966239);
  static const Color categoryRestaurantLight = Color(0xFF6C7738);
  static const Color categoryMarketLight = Color(0xFF3E805C);
  static const Color categoryHospitalLight = Color(0xFF35789C);
  static const Color categoryBarberLight = Color(0xFF6F67A0);

  // ── Transit lines — one tier calmer again, since a line covers far more
  // of the map than a pin does.
  static const Color transitMinibus = Color(0xFFB37D6B); // H 40
  static const Color transitBus = Color(0xFF8E905C); // H 110
  static const Color transitSea = Color(0xFF5299A1); // H 205
  static const Color transitMetro = Color(0xFF778CB9); // H 265
  static const Color transitTram = Color(0xFFA67CA1); // H 330

  static const Color transitMinibusLight = Color(0xFF885645);
  static const Color transitBusLight = Color(0xFF676835);
  static const Color transitSeaLight = Color(0xFF277078);
  static const Color transitMetroLight = Color(0xFF50648E);
  static const Color transitTramLight = Color(0xFF7C5578);

  // ── Map themes — land / water / main-road, street view only (§10) ─────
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
