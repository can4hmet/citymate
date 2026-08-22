import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';

/// Decides where an incoming navigation should actually land.
///
/// A free function, not a method on the router, so the rules can be tested
/// exhaustively without a widget tree. Returns null to mean "let it
/// through" — go_router loops forever if you return the location it is
/// already going to, so every branch here checks before redirecting.
String? resolveAuthRedirect({
  required AuthState state,
  required String location,
  required bool onboardingCompleted,

  /// False while the launch sequence is still playing. Start-up normally
  /// beats the animation, so without this the splash would be replaced
  /// before it had drawn anything.
  bool splashSequenceDone = true,
}) {
  final path = Uri.parse(location).path;
  final isAuthScreen = _authScreens.contains(path);

  // Nothing is known yet: hold on the splash rather than guess. Guessing
  // "guest" here is what makes an app flash its sign-in screen at someone
  // who was signed in all along.
  if (!state.isResolved || !splashSequenceDone) {
    return path == AppRoutes.splash ? null : AppRoutes.splash;
  }

  if (state.isAuthenticated) {
    // A signed-in session means this device has been through onboarding
    // by definition — there is no path from "has an account" back to
    // "never opened the app before". Never gated by the flag below.
    if (isAuthScreen ||
        path == AppRoutes.splash ||
        path == AppRoutes.onboarding) {
      return _returnTarget(location);
    }
    return null;
  }

  // Guest from here down.
  if (!onboardingCompleted) {
    // First run: nothing but the flow itself is reachable. It ends on its
    // own choice page (sign in / sign up / continue as guest), each of
    // which marks the flag before navigating onward — so this branch is
    // never seen twice for the same install.
    return path == AppRoutes.onboarding ? null : AppRoutes.onboarding;
  }

  if (path == AppRoutes.splash || path == AppRoutes.onboarding) {
    return AppRoutes.home;
  }
  if (AppRoutes.guarded.contains(path)) {
    return AppRoutes.signInPathReturningTo(location);
  }
  return null;
}

const Set<String> _authScreens = {
  AppRoutes.signIn,
  AppRoutes.signUp,
  AppRoutes.forgotPassword,
  AppRoutes.phoneSignIn,
  AppRoutes.verifyCode,
};

String _returnTarget(String location) => safeReturnTarget(
  Uri.parse(location).queryParameters[AppRoutes.returnToParam],
);

/// Where to send someone who has just signed in.
///
/// The `from` value is attacker-influenced — it survives a deep link — so
/// it is validated rather than trusted. Anything that is not a plain
/// in-app path falls back to the home screen.
///
/// Public because the sign-in screen navigates on success itself rather
/// than leaving it to the guard. go_router reports the *stack base* as the
/// current location for imperatively pushed routes, so a refresh-driven
/// redirect never sees the `?from=` that a push put on screen. Doing it in
/// the screen keeps the behaviour independent of that detail — and this
/// function keeps both paths applying the same validation.
String safeReturnTarget(String? requested) {
  if (requested == null || requested.isEmpty) return AppRoutes.home;

  // Must be a relative path within the app. This rejects
  // `https://evil.example`, protocol-relative `//evil.example`, and
  // anything with a host or scheme of its own.
  final target = Uri.tryParse(requested);
  if (target == null ||
      target.hasScheme ||
      target.hasAuthority ||
      !requested.startsWith('/') ||
      requested.startsWith('//')) {
    return AppRoutes.home;
  }

  // Returning to an auth screen, the splash or onboarding would put the
  // user in a loop.
  if (_authScreens.contains(target.path) ||
      target.path == AppRoutes.splash ||
      target.path == AppRoutes.onboarding) {
    return AppRoutes.home;
  }

  return requested;
}
