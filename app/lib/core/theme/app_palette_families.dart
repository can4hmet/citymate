import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:flutter/material.dart';

/// The six business categories, as the map and the filter chips name them.
enum BusinessCategory { pharmacy, cafe, restaurant, market, hospital, barber }

/// The transit modes a city may run. Which of these a given city actually
/// shows is decided by its data, never by a fixed list (CLAUDE.md §5).
enum TransitMode { minibus, bus, sea, metro, tram }

/// Category pin colours for the active theme.
///
/// Held as its own object rather than eleven more fields on
/// `AppColorScheme`, and looked up by enum so a caller cannot pair the
/// wrong colour with a category. Identity lives in the hue and chroma,
/// which are identical across themes; only lightness differs, so a pin
/// stays legible whether it sits on a night map or a daylight one.
@immutable
class AppCategoryColors {
  const AppCategoryColors({
    required this.pharmacy,
    required this.cafe,
    required this.restaurant,
    required this.market,
    required this.hospital,
    required this.barber,
  });

  const AppCategoryColors.dark()
    : pharmacy = AppColors.categoryPharmacy,
      cafe = AppColors.categoryCafe,
      restaurant = AppColors.categoryRestaurant,
      market = AppColors.categoryMarket,
      hospital = AppColors.categoryHospital,
      barber = AppColors.categoryBarber;

  const AppCategoryColors.light()
    : pharmacy = AppColors.categoryPharmacyLight,
      cafe = AppColors.categoryCafeLight,
      restaurant = AppColors.categoryRestaurantLight,
      market = AppColors.categoryMarketLight,
      hospital = AppColors.categoryHospitalLight,
      barber = AppColors.categoryBarberLight;

  final Color pharmacy;
  final Color cafe;
  final Color restaurant;
  final Color market;
  final Color hospital;
  final Color barber;

  Color of(BusinessCategory category) => switch (category) {
    BusinessCategory.pharmacy => pharmacy,
    BusinessCategory.cafe => cafe,
    BusinessCategory.restaurant => restaurant,
    BusinessCategory.market => market,
    BusinessCategory.hospital => hospital,
    BusinessCategory.barber => barber,
  };

  List<Color> get all => [
    pharmacy,
    cafe,
    restaurant,
    market,
    hospital,
    barber,
  ];

  AppCategoryColors lerp(AppCategoryColors other, double t) =>
      AppCategoryColors(
        pharmacy: Color.lerp(pharmacy, other.pharmacy, t)!,
        cafe: Color.lerp(cafe, other.cafe, t)!,
        restaurant: Color.lerp(restaurant, other.restaurant, t)!,
        market: Color.lerp(market, other.market, t)!,
        hospital: Color.lerp(hospital, other.hospital, t)!,
        barber: Color.lerp(barber, other.barber, t)!,
      );
}

/// Transit line colours for the active theme — one chroma tier below
/// [AppCategoryColors], because a line covers far more of the map than a
/// pin does and would otherwise dominate it.
@immutable
class AppTransitColors {
  const AppTransitColors({
    required this.minibus,
    required this.bus,
    required this.sea,
    required this.metro,
    required this.tram,
  });

  const AppTransitColors.dark()
    : minibus = AppColors.transitMinibus,
      bus = AppColors.transitBus,
      sea = AppColors.transitSea,
      metro = AppColors.transitMetro,
      tram = AppColors.transitTram;

  const AppTransitColors.light()
    : minibus = AppColors.transitMinibusLight,
      bus = AppColors.transitBusLight,
      sea = AppColors.transitSeaLight,
      metro = AppColors.transitMetroLight,
      tram = AppColors.transitTramLight;

  final Color minibus;
  final Color bus;
  final Color sea;
  final Color metro;
  final Color tram;

  Color of(TransitMode mode) => switch (mode) {
    TransitMode.minibus => minibus,
    TransitMode.bus => bus,
    TransitMode.sea => sea,
    TransitMode.metro => metro,
    TransitMode.tram => tram,
  };

  List<Color> get all => [minibus, bus, sea, metro, tram];

  AppTransitColors lerp(AppTransitColors other, double t) => AppTransitColors(
    minibus: Color.lerp(minibus, other.minibus, t)!,
    bus: Color.lerp(bus, other.bus, t)!,
    sea: Color.lerp(sea, other.sea, t)!,
    metro: Color.lerp(metro, other.metro, t)!,
    tram: Color.lerp(tram, other.tram, t)!,
  );
}

/// Glyph per category and per transit mode.
///
/// Lives beside the colours because the two are always used together: a
/// pin is a colour *and* a glyph, and a legend row is a line colour *and*
/// a glyph. Keeping the lookup in one place is what stops the map and the
/// filter chips drifting into disagreeing about what a pharmacy looks
/// like.
extension BusinessCategoryGlyph on BusinessCategory {
  IconData get icon => switch (this) {
    BusinessCategory.pharmacy => AppIcons.categoryPharmacy,
    BusinessCategory.cafe => AppIcons.categoryCafe,
    BusinessCategory.restaurant => AppIcons.categoryRestaurant,
    BusinessCategory.market => AppIcons.categoryMarket,
    BusinessCategory.hospital => AppIcons.categoryHospital,
    BusinessCategory.barber => AppIcons.categoryBarber,
  };

  String get label => switch (this) {
    BusinessCategory.pharmacy => 'Eczane',
    BusinessCategory.cafe => 'Kafe',
    BusinessCategory.restaurant => 'Restoran',
    BusinessCategory.market => 'Market',
    BusinessCategory.hospital => 'Hastane',
    BusinessCategory.barber => 'Berber',
  };
}

extension TransitModeGlyph on TransitMode {
  IconData get icon => switch (this) {
    TransitMode.metro => AppIcons.transitMetro,
    TransitMode.tram => AppIcons.transitTram,
    TransitMode.bus => AppIcons.transitBus,
    TransitMode.minibus => AppIcons.transitMinibus,
    TransitMode.sea => AppIcons.transitSea,
  };

  String get label => switch (this) {
    TransitMode.metro => 'Metro',
    TransitMode.tram => 'Tramvay',
    TransitMode.bus => 'Otobüs',
    TransitMode.minibus => 'Dolmuş',
    TransitMode.sea => 'Vapur',
  };
}
