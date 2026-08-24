import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _prefsKey = 'selected_city_slug';

/// Which city the app is currently about, as a province slug.
///
/// Null means the question has not been answered yet, and the app opens on
/// the picker. Once answered it stays answered across cold starts: CLAUDE.md
/// §2 makes a single chosen city the product's whole shape, and asking again
/// every launch would turn the signature idea into a toll gate.
///
/// Stored on the device rather than on the account, deliberately. It is a
/// property of *this phone in this week*, not of a person — someone who
/// travels to Mersin and switches has not changed who they are, and syncing
/// it would mean a laptop in another city quietly moving the map on their
/// phone. Favourites, reviews and Premium are account-bound (§4); this is
/// not one of those.
final selectedCityControllerProvider =
    NotifierProvider<SelectedCityController, String?>(
      SelectedCityController.new,
    );

class SelectedCityController extends Notifier<String?> {
  @override
  String? build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getString(_prefsKey);
  }

  /// Remembers [slug] as the city the app is about.
  ///
  /// State first, disk second: the camera is already moving by the time
  /// this returns, and a write that has not landed yet must not hold the
  /// transition up.
  Future<void> select(String slug) async {
    state = slug;
    await ref.read(sharedPreferencesProvider).setString(_prefsKey, slug);
  }

  /// Forgets it, sending the app back to the picker.
  Future<void> clear() async {
    state = null;
    await ref.read(sharedPreferencesProvider).remove(_prefsKey);
  }
}
