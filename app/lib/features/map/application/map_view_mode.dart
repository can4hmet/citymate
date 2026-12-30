import 'package:citymate/core/utils/device_preference.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MapViewMode { street, satellite }

final mapViewModeProvider = NotifierProvider<MapViewPreference, MapViewMode>(
  MapViewPreference.new,
);

/// The device's opening view. The quick switch on a map never writes here.
class MapViewPreference extends DevicePreference<MapViewMode> {
  MapViewPreference()
    : super('map_view', MapViewMode.values, MapViewMode.street);
}
