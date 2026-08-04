import 'package:citymate/core/theme/app_color_scheme.dart' show AppColorScheme;
import 'package:flutter/painting.dart';

/// Raw color values transcribed directly from CLAUDE.md §10 (Tasarım Sistemi).
///
/// These are the source of truth for [AppColorScheme] and map theme tokens.
/// Nothing here is a Flutter theme construct — just the hex vocabulary.
abstract final class AppColors {
  const AppColors._();
  // Dark mode (default) — background/surface roles.
  static const Color darkBackground = Color(0xFF0B0F17);
  static const Color darkSurface = Color(0xFF121826);
  static const Color darkElevatedSurface = Color(0xFF1A2336);
  static const Color darkBorder = Color(0xFF243049);
  static const Color darkTextPrimary = Color(0xFFEAEFF7);
  static const Color darkTextSecondary = Color(0xFF8A94A8);

  // Light mode — background/surface roles.
  static const Color lightBackground = Color(0xFFF2F5F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE3E8E4);
  static const Color lightTextPrimary = Color(0xFF16263D);
  static const Color lightTextSecondary = Color(0xFF5E6B7E);

  // Brand — shared across both themes (usage constraints differ, see
  // AppColorScheme's light-mode contrast rule).
  static const Color brandPrimary = Color(0xFFFF5A4E);
  static const Color accent = Color(0xFF3DDCD0);
  static const Color premiumGold = Color(0xFFF5C451);

  // Category pin colors.
  static const Color categoryPharmacy = Color(0xFFFF5A6E);
  static const Color categoryRestaurant = Color(0xFFFBBF24);
  static const Color categoryMarket = Color(0xFF34D399);
  static const Color categoryHospital = Color(0xFF38BDF8);
  static const Color categoryBarber = Color(0xFFA78BFA);
  static const Color categoryCafe = Color(0xFFF97316);

  // Transit line colors.
  static const Color transitMetro = Color(0xFF5B7CFA);
  static const Color transitTram = Color(0xFFE0508F);
  static const Color transitBus = Color(0xFF8FB339);
  static const Color transitMinibus = Color(0xFFB08968);
  static const Color transitSea = Color(0xFF2E86AB);

  // Map themes — land / water / main-road triples. Street view only (§10);
  // defined now even though no map exists yet, so the vocabulary is ready
  // for increment 3.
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
