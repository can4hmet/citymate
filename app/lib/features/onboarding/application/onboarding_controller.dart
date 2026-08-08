import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _prefsKey = 'onboarding_completed';

/// Whether this device has been through the first-run flow (intro slides,
/// permission priming, the sign-in/sign-up/guest choice) at least once.
///
/// A guest sees that flow exactly once per install, not once per cold
/// start — nothing is more likely to make someone delete an app than
/// being walked through the same three slides every single time they
/// open it. Signed-in returning users never see it at all regardless of
/// this flag: the router checks auth state first.
final onboardingControllerProvider =
    NotifierProvider<OnboardingController, bool>(OnboardingController.new);

class OnboardingController extends Notifier<bool> {
  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_prefsKey) ?? false;
  }

  Future<void> markCompleted() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setBool(_prefsKey, true);
  }
}
