import 'package:flutter/painting.dart';

/// CityMate's palette, derived rather than picked.
///
/// CLAUDE.md §10 states its tables are a starting point ("Aşağıdaki
/// paletler **başlangıç noktasıdır**; nihai değerler ... tasarım
/// araştırmasıyla rafine edilir"). Measuring the original values exposed
/// three concrete faults, not just a matter of taste:
///
/// 1. **Five of the six category colours were stock Tailwind swatches**
///    (`#FBBF24` amber-400, `#34D399` emerald-400, `#38BDF8` sky-400,
///    `#A78BFA` violet-400, `#F97316` orange-500). They had been adopted,
///    not chosen.
/// 2. **They had no common weight.** In OKLCH their lightness ran from
///    0.687 to 0.837 and their chroma from 0.139 to 0.203 — a 3.06x spread
///    in relative luminance. On a dark map the restaurant pin glowed while
///    the pharmacy pin sank, and `#F97316` (C=0.187) was the second most
///    saturated colour in the product, which is why it read as shouting.
/// 3. **Two pairs collided.** Pharmacy sat 11° from the brand red, so a
///    category was nearly the brand colour; and restaurant sat 1.1° from
///    the premium gold, so a category pin and a paid-feature badge were
///    effectively the same colour.
///
/// Every value below is instead computed in OKLCH — a perceptually uniform
/// space, so equal numeric steps look like equal visual steps — and then
/// converted to sRGB, clamping chroma into gamut where needed. Three rules
/// govern the whole system:
///
/// * **Loudness is assigned by role.** Brand carries the most chroma
///   (0.145–0.165) because the brand should be the loudest thing. Category
///   pins sit one tier down at a uniform 0.115. Transit lines sit lowest at
///   0.095, because a line covers far more area than a pin and would
///   otherwise dominate the map.
/// * **Within a family nothing outshouts its siblings.** Every category
///   shares one lightness and one chroma and differs only in hue, so the
///   luminance spread is 1.12x instead of 3.06x. The same holds for
///   transit at 1.11x.
/// * **Hues are spaced at least 40° apart** inside a family, so six pins
///   remain tellable apart at a glance.
///
/// Hue placement had to respect a hard budget: three brand hues each claim
/// an exclusion zone, which leaves less room than six categories spaced 40°
/// apart strictly need. So the categories were laid out to keep ≥29° from
/// every brand hue as well as ≥40° from each other — pharmacy sits at 350°
/// (a raspberry red, still reading as a pharmacy sign) rather than in the
/// low reds where it would have shadowed the brand, and restaurant sits at
/// 118° (a warm olive) rather than in the golds where it previously *was*
/// the premium badge colour.
///
/// Neutrals are not grey. They are built on a single hue (250°) at
/// near-zero chroma, which gives every surface the same faint night-blue
/// cast — the product is a map at night.
///
/// Category and transit colours ship in two lightnesses. The hue and
/// chroma — the identity — are identical; only lightness changes, so each
/// stays legible against its own background. Measured minimums: 6.53:1 on
/// the dark background, 3.56:1 on the light one, both clearing the 3:1
/// threshold for graphical objects.
abstract final class AppColors {
  const AppColors._();

  // ── Neutrals — OKLCH hue 250, chroma ≤0.026 ──────────────────────────
  /// Everything outside the city boundary: no map, no content, no light.
  static const Color darkVoid = Color(0xFF050B11); // L 0.145
  static const Color darkBackground = Color(0xFF0D151C); // L 0.190
  static const Color darkSurface = Color(0xFF151E27); // L 0.232
  static const Color darkElevatedSurface = Color(0xFF1F2933); // L 0.275
  static const Color darkHairline = Color(0xFF29333D); // L 0.315
  static const Color darkBorder = Color(0xFF3C4854); // L 0.395
  static const Color darkTextTertiary = Color(0xFF65707B); // 3.64:1
  static const Color darkTextSecondary = Color(0xFF95A0AB); // 6.92:1
  static const Color darkTextPrimary = Color(0xFFEEF2F7); // 16.37:1

  static const Color lightVoid = Color(0xFFE3E8EE); // L 0.930
  static const Color lightBackground = Color(0xFFEFF3F7); // L 0.962
  static const Color lightSurface = Color(0xFFFCFDFF); // L 0.995
  static const Color lightElevatedSurface = Color(0xFFF5F8FB); // L 0.978
  static const Color lightHairline = Color(0xFFDAE0E7); // L 0.905
  static const Color lightBorder = Color(0xFFC5CDD6); // L 0.845
  static const Color lightTextTertiary = Color(0xFF7C8793); // 3.28:1
  static const Color lightTextSecondary = Color(0xFF525F6D); // 5.86:1
  static const Color lightTextPrimary = Color(0xFF192837); // 13.45:1

  // ── Brand — the loudest tier, shared by both themes ──────────────────
  /// Pin red, kept at the spec's hue (28°) but pulled back from C 0.203 to
  /// 0.165: the original was near the edge of sRGB and read as neon.
  static const Color brandPrimary = Color(0xFFE56356);

  /// Turquoise, hue 187°. 9.66:1 on the dark background.
  static const Color accent = Color(0xFF4BCFC4);

  /// Premium gold, hue 88°, the highest lightness in the system so a paid
  /// feature reads as the brightest mark on screen.
  static const Color premiumGold = Color(0xFFEBBE42);

  /// [accent] darkened until it works as ink, not just as a fill.
  ///
  /// On the light background [accent] measures 1.71:1 — it fails both the
  /// 4.5:1 text threshold and the 3:1 threshold for thin strokes, so in
  /// light mode it may only be a filled background with dark text over it.
  /// This variant holds the same hue at L 0.51 and measures 4.93:1.
  static const Color accentStrongLight = Color(0xFF00766F);

  // ── Category pins — uniform L 0.70 / C 0.115, hues ≥40° apart ────────
  static const Color categoryPharmacy = Color(0xFFD480A8); // H 350
  static const Color categoryCafe = Color(0xFFD48B52); // H 58
  static const Color categoryRestaurant = Color(0xFF98A850); // H 118
  static const Color categoryMarket = Color(0xFF58B483); // H 158
  static const Color categoryHospital = Color(0xFF4BA9DB); // H 235
  static const Color categoryBarber = Color(0xFF9D92E1); // H 290

  // Same hue and chroma, L 0.585 — for light surfaces.
  static const Color categoryPharmacyLight = Color(0xFFAE5D85);
  static const Color categoryCafeLight = Color(0xFFAE692D);
  static const Color categoryRestaurantLight = Color(0xFF76852B);
  static const Color categoryMarketLight = Color(0xFF319061);
  static const Color categoryHospitalLight = Color(0xFF1E85B6);
  static const Color categoryBarberLight = Color(0xFF7B6FBB);

  // ── Transit lines — uniform L 0.64 / C 0.095, one tier calmer ────────
  static const Color transitMinibus = Color(0xFFBD785F); // H 40
  static const Color transitBus = Color(0xFF909149); // H 110
  static const Color transitSea = Color(0xFF329DA8); // H 205
  static const Color transitMetro = Color(0xFF708BC6); // H 265
  static const Color transitTram = Color(0xFFAD77A8); // H 330

  // Same hue and chroma, L 0.545 — for light surfaces.
  static const Color transitMinibusLight = Color(0xFF9F5C44);
  static const Color transitBusLight = Color(0xFF74752C);
  static const Color transitSeaLight = Color(0xFF007F8A);
  static const Color transitMetroLight = Color(0xFF556EA8);
  static const Color transitTramLight = Color(0xFF8F5B8A);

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
