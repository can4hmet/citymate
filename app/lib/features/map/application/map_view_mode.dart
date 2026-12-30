import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum MapViewMode { street, satellite }

final mapViewModeProvider = NotifierProvider<MapViewPreference, MapViewMode>(
  MapViewPreference.new,
);

/// The device's opening view. The quick switch on a map never writes here.
class MapViewPreference extends Notifier<MapViewMode> {
  static const _key = 'map_view';
  bool _saving = false;

  @override
  MapViewMode build() {
    final value = ref.watch(sharedPreferencesProvider).get(_key);
    return value == MapViewMode.satellite.name
        ? MapViewMode.satellite
        : MapViewMode.street;
  }

  Future<bool> save(MapViewMode mode) async {
    if (_saving) return false;
    if (state == mode) return true;
    final prefs = ref.read(sharedPreferencesProvider);
    _saving = true;
    try {
      if (!await prefs.setString(_key, mode.name)) {
        throw StateError('Preference write failed');
      }
      if (!ref.mounted) return false;
      state = mode;
      return true;
    } on Object {
      // The plugin changes its cache before the platform acknowledges a write.
      try {
        await prefs.reload();
      } on Object {
        // Keep the last confirmed value in this notifier.
      }
      return false;
    } finally {
      _saving = false;
    }
  }
}
