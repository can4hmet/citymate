import 'dart:convert';

import 'package:citymate/core/utils/turkish_fold.dart';
import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where the province boundaries live in the bundle.
const String provincesAsset = 'assets/geo/provinces.geojson';

/// The 81 provinces, plus the document the map draws them from.
///
/// One object holding both halves on purpose. The list and the map are two
/// views of the same file, and handing them out separately invites the two
/// to be loaded twice, or worse, from different places — a name in the list
/// pointing at a shape the map drew from something else.
@immutable
class ProvinceAtlas {
  const ProvinceAtlas({required this.provinces, required this.geoJson});

  /// Every province, in Turkish alphabetical order. The order the list
  /// screen shows and the order search results keep.
  final List<Province> provinces;

  /// The raw GeoJSON, exactly as it sits in the bundle, for the map's
  /// source. Not re-encoded from the parsed form: the map wants the file,
  /// and re-encoding it would be a second chance to change it.
  final String geoJson;

  /// The province with this slug, or null if there is no such province.
  ///
  /// Null rather than throwing because the caller is usually a deep link,
  /// and a stranger's `/sehir/atlantis` should land on the picker, not on a
  /// crash.
  Province? bySlug(String slug) {
    for (final province in provinces) {
      if (province.slug == slug) return province;
    }
    return null;
  }

  /// Provinces whose name begins with what someone typed, in the same order
  /// as the list.
  ///
  /// Turkish-folded, so "sirnak" finds Şırnak — see [turkishStartsWith] for
  /// why that is not optional on this keyboard, and why the match is a
  /// prefix rather than a substring. An empty query returns everything,
  /// which is what keeps the list whole before anyone types.
  List<Province> search(String query) {
    if (foldTurkish(query).isEmpty) return provinces;
    return provinces
        .where((province) => turkishStartsWith(province.name, query))
        .toList(growable: false);
  }
}

/// Reads and parses the atlas from a bundle.
///
/// Takes the bundle rather than reaching for `rootBundle` so a test can
/// hand it one — and so this stays a plain function, testable without a
/// container.
Future<ProvinceAtlas> loadProvinceAtlas(AssetBundle bundle) async {
  final document = await bundle.loadString(provincesAsset);
  final decoded = jsonDecode(document) as Map<String, dynamic>;
  final features = (decoded['features'] as List<dynamic>)
      .cast<Map<String, dynamic>>();

  final provinces = features.map(Province.fromFeature).toList()
    ..sort((a, b) => compareTurkish(a.name, b.name));

  return ProvinceAtlas(
    provinces: List.unmodifiable(provinces),
    geoJson: document,
  );
}

/// The atlas, read from the bundle once per run.
///
/// A `FutureProvider` rather than a `FutureBuilder` in the screen: the
/// document is 310 KB and the city screen is not the only thing that will
/// want it. Kept alive for the process, because the file cannot change
/// under a running app.
final provinceAtlasProvider = FutureProvider<ProvinceAtlas>((ref) {
  return loadProvinceAtlas(rootBundle);
});
