import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Device choices are shown as selected only after the platform saves them.
abstract class DevicePreference<T extends Enum> extends Notifier<T> {
  DevicePreference(this._key, this._values, this._default);

  final String _key;
  final List<T> _values;
  final T _default;
  bool _saving = false;

  @override
  T build() {
    final stored = ref.watch(sharedPreferencesProvider).get(_key);
    return _values.firstWhere(
      (option) => option.name == stored,
      orElse: () => _default,
    );
  }

  Future<bool> save(T mode) async {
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
