import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _prefsKey = 'onboarding_completed';

/// Build with `--dart-define=ALWAYS_ONBOARDING=true` to make the first-run
/// flow appear on every launch instead of once per install.
///
/// This exists because the flow is otherwise close to untestable on a real
/// device: seeing it a second time means deleting and reinstalling the app,
/// which on a sideloaded build is several minutes of work for one look at
/// three slides. Nothing reads it unless the define is passed, so the
/// shipped behaviour is unchanged and the tests below never see it.
///
/// Deliberately not gated on kDebugMode: the builds worth testing this on
/// are release builds, because that is what goes on the phone.
const _alwaysShowOnboarding = bool.fromEnvironment('ALWAYS_ONBOARDING');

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
    if (_alwaysShowOnboarding) return false;
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_prefsKey) ?? false;
  }

  /// Completes this run immediately. The future reports whether the next
  /// launch will remember it, even if the platform store is unavailable.
  Future<bool> markCompleted() async {
    state = true;
    final prefs = ref.read(sharedPreferencesProvider);
    try {
      return await prefs.setBool(_prefsKey, true);
    } on Exception {
      return false;
    }
  }
}
