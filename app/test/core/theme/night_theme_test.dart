import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/design_system/tokens/app_colors.dart';
import 'package:citymate/features/city/data/province_canvas_palette.dart';
import 'package:citymate/features/map/data/map_style.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color ink, Color ground) =>
    (ink.computeLuminance() + .05) / (ground.computeLuminance() + .05);

void main() {
  test(
    'Dark links and light links are distinct from filled actions as needed',
    () {
      final day = AppColorScheme.light();
      final night = AppColorScheme.dark();
      expect(day.accent, AppColors.brand);
      expect(night.brand, day.brand);
      expect(night.accent, isNot(night.brand));
      for (final surface in [
        night.background,
        night.surface,
        night.surfaceMuted,
      ]) {
        expect(_contrast(night.accent, surface), greaterThanOrEqualTo(4.5));
      }
      expect(
        day.lerp(night, .5).accent,
        Color.lerp(day.accent, night.accent, .5),
      );
      expect(day.copyWith(accent: night.accent).accent, night.accent);
    },
  );

  test('Default dark maps keep land, water, labels, and roads distinct', () {
    final city = MapTheme.defaultDark.palette;
    final picker = ProvinceCanvasPalette.dark();
    expect(
      city.land.computeLuminance(),
      greaterThan(AppColors.darkVoid.computeLuminance()),
    );
    expect(_contrast(city.label, city.water), greaterThanOrEqualTo(4.5));
    expect(_contrast(city.mainRoad, city.land), greaterThanOrEqualTo(3));
    expect(_contrast(picker.labelInk, picker.land), greaterThanOrEqualTo(4.5));
    expect(_contrast(picker.land, picker.ground), greaterThanOrEqualTo(2));
  });
}
