import 'package:citymate/features/city/data/province_repository.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Read against the real shipped asset rather than a fixture. A fixture
/// would prove the parser parses a fixture; what actually has to hold is
/// that the file `tools/geo/build_boundaries.py` writes and the code that
/// reads it still agree — which is a thing that breaks quietly the day the
/// generator's property names change.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProvinceAtlas atlas;

  setUpAll(() async {
    atlas = await loadProvinceAtlas(rootBundle);
  });

  group('loading', () {
    test('reads all 81 provinces', () {
      expect(atlas.provinces, hasLength(81));
    });

    test('keeps the raw document, so the map is not handed a rebuild', () {
      // The map draws from the same bytes the list was parsed out of. Two
      // parses would mean two chances to disagree about which shape belongs
      // to which name.
      expect(atlas.geoJson, startsWith('{"type":"FeatureCollection"'));
    });

    test('carries the fields the camera and the label both need', () {
      final mersin = atlas.bySlug('mersin')!;
      expect(mersin.id, '33');
      expect(mersin.name, 'Mersin');
      expect(mersin.isOpen, isTrue);
      expect(mersin.centre.latitude, closeTo(36.73, 0.05));
      expect(mersin.centre.longitude, closeTo(33.75, 0.05));
      expect(mersin.bounds.contains(mersin.centre), isTrue);
    });

    test('every province has a bounding box that contains its centre', () {
      for (final province in atlas.provinces) {
        expect(
          province.bounds.contains(province.centre),
          isTrue,
          reason: '${province.name} has a centre outside its own bounds',
        );
      }
    });

    test('Mersin is the only province open for the pilot', () {
      final open = atlas.provinces.where((p) => p.isOpen).toList();
      expect(open.map((p) => p.slug), ['mersin']);
    });
  });

  group('ordering', () {
    test('is the Turkish alphabet, not the code-unit one', () {
      final names = atlas.provinces.map((p) => p.name).toList();
      expect(names.first, 'Adana');
      // The four that a default sort exiles below Zonguldak.
      expect(names.last, 'Zonguldak');
      expect(names.indexOf('Çanakkale'), lessThan(names.indexOf('Denizli')));
      expect(names.indexOf('Iğdır'), lessThan(names.indexOf('Isparta')));
      expect(names.indexOf('Şanlıurfa'), lessThan(names.indexOf('Tekirdağ')));
      expect(names.indexOf('Şırnak'), greaterThan(names.indexOf('Sinop')));
    });
  });

  group('search', () {
    test('an empty query leaves the list whole and in order', () {
      expect(atlas.search(''), hasLength(81));
      expect(atlas.search('   ').first.name, 'Adana');
    });

    test('finds a province typed without its Turkish letters', () {
      expect(atlas.search('sirnak').single.name, 'Şırnak');
      expect(atlas.search('igdir').single.name, 'Iğdır');
      expect(atlas.search('canakkale').single.name, 'Çanakkale');
      expect(atlas.search('istanbul').single.name, 'İstanbul');
    });

    test('finds a province by the middle of a long name', () {
      expect(atlas.search('maras').single.name, 'Kahramanmaraş');
      expect(atlas.search('karahisar').single.name, 'Afyonkarahisar');
    });

    test('returns several when several match, still in order', () {
      final results = atlas.search('an');
      expect(results.length, greaterThan(1));
      expect(results.map((p) => p.name), contains('Adana'));
      final names = results.map((p) => p.name).toList();
      final sorted = [...names]..sort((a, b) => a.compareTo(b));
      expect(names, isNot(sorted), reason: 'a default sort would differ');
    });

    test('returns nothing for a query that matches nothing', () {
      expect(atlas.search('kopenhag'), isEmpty);
    });
  });

  group('lookup', () {
    test('finds a province by slug', () {
      expect(atlas.bySlug('adana')!.name, 'Adana');
    });

    test('answers null for a slug that is not a province', () {
      // The deep link /sehir/atlantis has to land somewhere sane rather
      // than throwing on a stranger's tap.
      expect(atlas.bySlug('atlantis'), isNull);
    });
  });

  group('Province', () {
    test('reports its own equality by identity, not by object', () {
      final a = atlas.bySlug('mersin')!;
      final b = atlas.bySlug('mersin')!;
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(atlas.bySlug('adana')));
    });

    test('refuses a feature missing a field the app depends on', () {
      expect(
        () => Province.fromFeature(const {
          'properties': {'id': '99', 'name': 'Nowhere'},
        }),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
