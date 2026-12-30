import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/features/map/application/distance_unit.dart';
import 'package:citymate/features/map/presentation/widgets/map_scale_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const city = CameraPosition(target: LatLng(36.72829, 33.7451), zoom: 8);
  final line = find.byKey(const Key('map-scale-line'));

  for (final dark in [false, true]) {
    testWidgets(
      'map scale measures the current view and passes taps through, dark $dark',
      (t) async {
        SharedPreferences.setMockInitialValues({'distance_unit': 'unknown'});
        final prefs = await SharedPreferences.getInstance();
        final camera = ValueNotifier<CameraPosition>(city);
        addTearDown(camera.dispose);
        var taps = 0;
        await t.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => t.binding.setSurfaceSize(null));
        await t.pumpWidget(
          ProviderScope(
            overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              theme: dark ? AppTheme.dark() : AppTheme.light(),
              home: MediaQuery(
                data: const MediaQueryData(
                  textScaler: TextScaler.linear(2.16),
                  disableAnimations: true,
                ),
                child: Scaffold(
                  body: Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => taps++,
                        ),
                      ),
                      Center(
                        child: ValueListenableBuilder(
                          valueListenable: camera,
                          builder: (_, position, _) =>
                              MapScaleBar(camera: position),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        void check(String text, String spoken, double pixels) {
          expect(find.text(text), findsOneWidget);
          expect(
            find.bySemanticsLabel('Harita ölçeği, $spoken'),
            findsOneWidget,
          );
          expect(t.getSize(line).width, closeTo(pixels, .01));
          expect(t.takeException(), isNull);
        }

        check('20 km', '20 kilometre', 81.616);
        await t.tapAt(t.getCenter(line));
        expect(taps, 1);
        camera.value = const CameraPosition(target: LatLng(0, 0), zoom: 12);
        await t.pump();
        check('1 km', '1 kilometre', 52.331);
        camera.value = const CameraPosition(target: LatLng(60, 0), zoom: 12);
        await t.pump();
        check('500 m', '500 metre', 52.331);
        camera.value = const CameraPosition(
          target: LatLng(37.5, 33),
          zoom: 11.5,
        );
        await t.pump();
        check('2 km', '2 kilometre', 93.283);
        final scope = ProviderScope.containerOf(
          t.element(find.byType(MapScaleBar)),
        );
        await scope.read(distanceUnitProvider.notifier).save(DistanceUnit.mi);
        await t.pump();
        check('1 mi', '1 mil', 75.063);
        camera.value = const CameraPosition(target: LatLng(40, 33), zoom: 18);
        await t.pump();
        check('50 ft', '50 fit', 66.63);
        await scope.read(distanceUnitProvider.notifier).save(DistanceUnit.km);
        await t.pump();
        check('20 m', '20 metre', 87.44);
        // A tight overlay must choose a smaller distance, not clip the line.
        camera.value = city;
        await t.binding.setSurfaceSize(const Size(80, 640));
        await t.pump();
        check('10 km', '10 kilometre', 40.808);
      },
    );
  }
}
