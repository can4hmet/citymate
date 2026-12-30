import 'package:flutter/painting.dart';

/// CityMate's palette: a live blue gradient identity, neutral chrome around
/// it, and colour that is data everywhere else.
///
/// This is the second palette this project has shipped. The first was a
/// single desaturated navy ink used for every surface and every emphasis
/// block — rigorous, but it read as a fintech-compliance app, not a place
/// you'd want to go explore a city. The mark this product now ships with
/// (`city mate icon.jpeg`) is a vivid cyan-to-royal-blue gradient pin, and
/// the interface was still flat ink. This revision brings the two into
/// agreement:
///
/// * **The brand is a gradient, and it does not invert with theme.** Most
///   of this system inverts between light and dark — surfaces, text,
///   hairlines all flip. The brand gradient is the one constant: the same
///   [gradientTop] → [gradientMid] → [gradientBottom] sweep sits behind
///   every primary button, header and splash frame in both themes, exactly
///   like the mark itself does. [brand] and [onBrand] remain the flat
///   button pair. [darkAccent] brightens foreground links and action
///   icons against blue-grey surfaces.
/// * **Everything that is not the brand stays quiet.** Backgrounds,
///   surfaces, hairlines and text are still one desaturated hue at
///   different lightnesses, and still fully invert between themes. The
///   restraint that made the first palette work is kept — only the one
///   hero role changes.
/// * **Colour is data, never decoration**, unchanged from before: category
///   and transit hues carry meaning and appear only where that meaning is
///   (a pin, a line, a filter chip), never as chrome. Their chroma is
///   raised slightly in this revision so they read as confidently as the
///   new gradient does; they were tuned to sit muted beside a monochrome
///   interface that no longer exists.
/// * **Three functional colours, one job each**, also unchanged:
///   [premiumGoldDark]/[premiumGoldLight] mark a paid feature,
///   [errorLight]/[errorDark] a failure, [successLight]/[successDark] a
///   confirmation.
///
/// See `tools/palette/oklch.py` for the original palette derivation and
/// `tools/icons/process_logo.py` for the gradient sampled from the mark.
/// Tests under `test/design_system/tokens` check contrast on the actual surfaces.
abstract final class AppColors {
  const AppColors._();

  // ── Light — pale ground, white cards, dark ink ─────────────────────────
  static const Color lightVoid = Color(0xFFE3E8EF);
  static const Color lightBackground = Color(0xFFF0F4F9); // L 0.965
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceMuted = Color(0xFFE0E8F4); // pale fills
  static const Color lightHairline = Color(0xFFD8DEE7);
  static const Color lightBorder = Color(0xFFC7CEDA);
  static const Color lightTextTertiary = Color(
    0xFF5A687C,
  ); // 4.59:1 on surfaceMuted
  static const Color lightTextSecondary = Color(
    0xFF4D5B70,
  ); // 5.59:1 on surfaceMuted
  static const Color lightTextPrimary = Color(0xFF122136); // 14.66:1

  // ── Dark — blue-grey surfaces, pale ink ────────────────────────────────
  static const Color darkVoid = Color(0xFF101C30);
  static const Color darkBackground = Color(0xFF18263B);
  static const Color darkSurface = Color(0xFF253851);
  static const Color darkSurfaceMuted = Color(0xFF314762);
  static const Color darkHairline = Color(0xFF3B506B);
  static const Color darkBorder = Color(0xFF7F9BB9);
  static const Color darkTextTertiary = Color(0xFFABBDD6);
  static const Color darkTextSecondary = Color(0xFFC2D1E6);
  static const Color darkTextPrimary = Color(0xFFF2F5FB);

  /// Text and control icons on dark surfaces. Brand fills stay theme-independent.
  static const Color darkAccent = Color(0xFF88C7FF);

  // Higher contrast keeps the same blue hues and independent map colours.
  // The least favourable surface is the muted one in each theme.
  static const Color contrastBlue = Color(0xFF0043AB);
  static const Color contrastLightBackground = Color(0xFFF7FAFF);
  static const Color contrastLightMuted = Color(0xFFEFF3F9);
  static const Color contrastLightHairline = Color(0xFF68788F);
  static const Color contrastLightBorder = Color(0xFF455D7B);
  static const Color contrastLightPrimary = Color(0xFF060E1A);
  static const Color contrastLightSecondary = Color(0xFF23324A);
  static const Color contrastLightTertiary = Color(0xFF37445B);
  static const Color contrastLightError = Color(0xFF811F20);
  static const Color contrastLightSuccess = Color(0xFF064129);
  static const Color contrastLightGold = Color(0xFF674906);
  static const Color contrastDarkBackground = Color(0xFF0A1526);
  static const Color contrastDarkSurface = Color(0xFF122138);
  static const Color contrastDarkMuted = Color(0xFF1A2D48);
  static const Color contrastDarkHairline = Color(0xFF7D8FAE);
  static const Color contrastDarkBorder = Color(0xFFA3BCD9);
  static const Color contrastDarkSecondary = Color(0xFFE4EEFF);
  static const Color contrastDarkTertiary = Color(0xFFCADDF7);
  static const Color contrastDarkAccent = Color(0xFFA3D8FF);
  static const Color contrastDarkError = Color(0xFFFFBFBF);
  static const Color contrastDarkSuccess = Color(0xFF7FFABD);
  static const Color contrastDarkGold = Color(0xFFFFE292);

  // Settings index icon wells, shared across themes. Keep their colours
  // independent of places on the map.
  static const Color settingsBlue = Color(0xFF247EF3);
  static const Color settingsCoral = Color(0xFFF45362);
  static const Color settingsPurple = Color(0xFF755BDF);
  static const Color settingsIndigo = Color(0xFF6274EF);
  static const Color settingsGreen = Color(0xFF11A879);
  static const Color settingsSlate = Color(0xFF69819F);
  static const Color settingsCyan = Color(0xFF1194CF);
  static const Color settingsOrange = Color(0xFFD8761A);
  static const Color settingsGray = Color(0xFF7F8DA1);

  // ── Brand — the one role that does not invert ───────────────────────────
  // Read straight from the mark: light cyan-blue at the pin's crown,
  // deepening to a royal blue at its point. OKLCH H≈246→266, chroma raised
  // step by step so the sweep looks continuous rather than banded.
  static const Color gradientTop = Color(0xFF54ACF4); // L .721 C .135 H 246
  static const Color gradientMid = Color(0xFF1C7DEE); // L .599 C .190 H 256
  static const Color gradientBottom = Color(0xFF2043CD); // L .459 C .215 H 266

  /// Flat stand-in for [gradientMid]/[gradientBottom], tuned to the
  /// lightest value on the H 256 line that still clears 4.5:1 under white —
  /// so anywhere this is used with [onBrand] text is safe without checking
  /// case by case.
  static const Color brand = Color(0xFF0074E8);
  static const Color onBrand = Color(0xFFFFFFFF);

  // ── Functional — one job each, never decorative ───────────────────────
  static const Color premiumGoldDark = Color(0xFFD6B35A); // 7.58:1 on dark
  static const Color premiumGoldLight = Color(0xFF97750D); // 3.91:1 on light

  static const Color errorLight = Color(0xFFAF3C3A); // 5.39:1 on light
  static const Color errorDark = Color(0xFFFFAAA4); // 8.37:1 on dark
  static const Color successLight = Color(0xFF397949); // 4.75:1 on light
  static const Color successDark = Color(0xFF80D9A6); // 8.99:1 on dark

  // ── Category pins — map data only, never interface chrome ─────────────
  // Hues re-spaced around the wider brand gradient (H 246→266 is now live
  // territory, not empty): every category sits ≥29° clear of that band and
  // ≥30° from its neighbours. Chroma raised from 0.088 to 0.135 — these
  // used to sit beside a monochrome interface and had to stay quiet beside
  // it; now they sit beside a vivid gradient and were vanishing next to it.
  static const Color categoryPharmacy = Color(0xFFE37FB0); // H 350
  static const Color categoryCafe = Color(0xFFE48C4A); // H 55
  static const Color categoryRestaurant = Color(0xFFA2AE3F); // H 115
  static const Color categoryMarket = Color(0xFF5FBC76); // H 150
  static const Color categoryHospital = Color(0xFF00B9D2); // H 212
  static const Color categoryBarber = Color(0xFFB290EC); // H 300

  static const Color categoryPharmacyLight = Color(0xFFA04374);
  static const Color categoryCafeLight = Color(0xFF9F5000);
  static const Color categoryRestaurantLight = Color(0xFF677000);
  static const Color categoryMarketLight = Color(0xFF157E3C);
  static const Color categoryHospitalLight = Color(0xFF007687);
  static const Color categoryBarberLight = Color(0xFF7653AA);

  // ── Transit lines — one chroma tier calmer than pins ───────────────────
  static const Color transitMinibus = Color(0xFFD88577); // H 30
  static const Color transitBus = Color(0xFFB89B4B); // H 90
  static const Color transitSea = Color(0xFF49B49B); // H 175
  static const Color transitMetro = Color(0xFF4FAAD3); // H 230
  static const Color transitTram = Color(0xFFBC89C7); // H 320

  static const Color transitMinibusLight = Color(0xFF8F4439);
  static const Color transitBusLight = Color(0xFF735A00);
  static const Color transitSeaLight = Color(0xFF006E5B);
  static const Color transitMetroLight = Color(0xFF006789);
  static const Color transitTramLight = Color(0xFF774882);

  // ── Map themes — land / water / main-road, street view only (§10) ─────
  //
  // The three tokens are roles, not literal fills. Land is the ground the
  // city sits on, and it is always a step brighter than that theme's void
  // (§2's removed outside), so the city reads as the one lit thing on the
  // screen in either theme. Main-road is the road *surface*; everything
  // else — side streets, buildings, rails, borders, the casing line — is
  // derived from the distance between these two. See map_style.dart.
  //
  // The map follows the app’s light and dark themes.
  static const Color mapDefaultLightLand = Color(0xFFECF0F7);
  static const Color mapDefaultLightWater = Color(0xFFB8D5EF);
  static const Color mapDefaultLightMainRoad = Color(0xFFFFFFFF);

  static const Color mapDefaultDarkLand = Color(0xFF202F44);
  static const Color mapDefaultDarkWater = Color(0xFF244B68);
  static const Color mapDefaultDarkMainRoad = Color(0xFF637F9E);
}
