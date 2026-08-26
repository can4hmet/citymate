import 'package:citymate/features/city/data/province_outline.dart';
import 'package:citymate/features/city/data/province_repository.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// The province's own shape, small, for the card that opens on a tap.
///
/// It comes from the file the map is already drawing — nothing is typed out
/// and nothing is fetched — so the card works in aeroplane mode for the same
/// reason the map does.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Map<String, ProvinceOutline> outlines;

  setUpAll(() async {
    final atlas = await loadProvinceAtlas(rootBundle);
    outlines = parseProvinceOutlines(atlas.geoJson);
  });

  test('has a shape for every province the list knows about', () async {
    final atlas = await loadProvinceAtlas(rootBundle);
    for (final province in atlas.provinces) {
      expect(
        outlines[province.slug],
        isNotNull,
        reason: '${province.name} has no outline',
      );
    }
  });

  test('keeps a province as rings of points, not as a bounding box', () {
    final mersin = outlines['mersin']!;
    expect(mersin.rings, isNotEmpty);
    expect(mersin.rings.first.length, greaterThan(20));
  });

  test('measures the box the shape has to be drawn into', () {
    final mersin = outlines['mersin']!;
    // Mersin is on the Mediterranean coast: roughly 32–35°E, 36–37.5°N.
    expect(mersin.bounds.left, greaterThan(30));
    expect(mersin.bounds.right, lessThan(36));
    expect(mersin.bounds.width, greaterThan(0));
    expect(mersin.bounds.height, greaterThan(0));
  });

  test('has nothing to say about a province that does not exist', () {
    expect(outlines['atlantis'], isNull);
  });
}
