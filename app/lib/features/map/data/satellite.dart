import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:citymate/features/city/domain/province.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show FutureProviderFamily;
import 'package:maplibre_gl/maplibre_gl.dart';

/// Mobile image sources accept NW, NE, SE, SW. The JPEG is already projected
/// to Web Mercator over this exact rectangle by the data pipeline.
class SatelliteImage {
  const SatelliteImage(this.province, this.bytes);
  final Province province;
  final Uint8List bytes;

  LatLngQuad get corners {
    final sw = province.bounds.southwest;
    final ne = province.bounds.northeast;
    return LatLngQuad(
      topLeft: LatLng(ne.latitude, sw.longitude),
      topRight: ne,
      bottomRight: LatLng(sw.latitude, ne.longitude),
      bottomLeft: sw,
    );
  }
}

/// A captive portal can return HTML with status 200. Only a bounded
/// TileJSON response with a usable HTTPS template counts as available.
Future<void> verifyLabelManifest(Stream<List<int>> response) async {
  final body = BytesBuilder(copy: false);
  await for (final chunk in response) {
    if (body.length + chunk.length > 1024 * 1024) {
      throw const FormatException('Oversized TileJSON');
    }
    body.add(chunk);
  }
  final manifest = jsonDecode(utf8.decode(body.takeBytes()));
  if (manifest is Map<String, dynamic> && manifest['tiles'] is List) {
    for (final value in (manifest['tiles'] as List).whereType<String>()) {
      final uri = Uri.tryParse(value);
      if (uri != null &&
          uri.scheme == 'https' &&
          uri.host.isNotEmpty &&
          value.contains('{z}') &&
          value.contains('{x}') &&
          value.contains('{y}')) {
        return;
      }
    }
  }
  throw const FormatException('No map tiles');
}

/// The image is local. Street names and roads still come from the same
/// online source as the street map. Check its TileJSON without disclosing
/// the selected province, coordinates or the user's account.
final FutureProvider<void> labelServiceProvider =
    FutureProvider.autoDispose<void>((ref) async {
      final client = HttpClient();
      ref.onDispose(() => client.close(force: true));
      Future<void> verify() async {
        final request = await client.getUrl(
          Uri.https('tiles.openfreemap.org', '/planet'),
        );
        request.followRedirects = false;
        final response = await request.close();
        if (response.statusCode != HttpStatus.ok) {
          throw const HttpException('Map data unavailable');
        }
        await verifyLabelManifest(response);
      }

      try {
        await verify().timeout(const Duration(seconds: 6));
      } finally {
        client.close(force: true);
      }
    }, retry: (_, _) => null);

final FutureProviderFamily<SatelliteImage, Province> satelliteImageProvider =
    FutureProvider.autoDispose.family<SatelliteImage, Province>((
      ref,
      province,
    ) async {
      await ref.watch(labelServiceProvider.future);
      final asset = await rootBundle.load(
        'assets/map/satellite/${province.slug}.jpg',
      );
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      if (bytes.length < 4 ||
          bytes[0] != 0xff ||
          bytes[1] != 0xd8 ||
          bytes[bytes.length - 2] != 0xff ||
          bytes.last != 0xd9) {
        throw const FormatException('Invalid satellite image');
      }
      return SatelliteImage(province, bytes);
    }, retry: (_, _) => null);
