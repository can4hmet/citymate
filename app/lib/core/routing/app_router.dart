import 'package:citymate/core/routing/app_route_transitions.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/splash_gate.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/domain/consent_decisions.dart';
import 'package:citymate/features/auth/domain/verification_channel.dart';
import 'package:citymate/features/auth/domain/verification_purpose.dart';
import 'package:citymate/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:citymate/features/auth/presentation/screens/new_password_screen.dart';
import 'package:citymate/features/auth/presentation/screens/phone_sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/required_consent_screen.dart';
import 'package:citymate/features/auth/presentation/screens/second_factor_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:citymate/features/auth/presentation/screens/verify_code_screen.dart';
import 'package:citymate/features/city/application/selected_city_controller.dart';
import 'package:citymate/features/city/presentation/screens/city_canvas_screen.dart';
import 'package:citymate/features/city/presentation/screens/city_screen.dart';
import 'package:citymate/features/legal/presentation/legal_document_screen.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/presentation/screens/first_run_flow_screen.dart';
import 'package:citymate/features/settings/presentation/screens/settings_screen.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_home_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // The router is built once and then *notified* of auth/onboarding
  // changes, rather than rebuilt by watching them. Rebuilding a GoRouter
  // throws away the navigation stack, so a token refresh would silently
  // drop the user back to the first screen.
  final authChanged = ValueNotifier<AuthState>(const AuthState.unknown());
  ref
    ..listen<AuthState>(
      authControllerProvider,
      (_, next) => authChanged.value = next,
      fireImmediately: true,
    )
    ..onDispose(authChanged.dispose);

  final onboardingChanged = ValueNotifier<bool>(
    ref.read(onboardingControllerProvider),
  );
  ref
    ..listen<bool>(
      onboardingControllerProvider,
      (_, next) => onboardingChanged.value = next,
    )
    ..onDispose(onboardingChanged.dispose);

  final cityChanged = ValueNotifier<String?>(
    ref.read(selectedCityControllerProvider),
  );
  ref
    ..listen<String?>(
      selectedCityControllerProvider,
      (_, next) => cityChanged.value = next,
    )
    ..onDispose(cityChanged.dispose);

  final splashChanged = ValueNotifier<bool>(ref.read(splashGateProvider));
  ref
    ..listen<bool>(splashGateProvider, (_, next) => splashChanged.value = next)
    ..onDispose(splashChanged.dispose);

  late final GoRouter router;
  router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: Listenable.merge([
      authChanged,
      onboardingChanged,
      cityChanged,
      splashChanged,
    ]),
    redirect: (context, state) => resolveAuthRedirect(
      state: ref.read(authControllerProvider),
      location: state.uri.toString(),
      // On a refresh go_router reports the base URI even if an OTP form
      // is pushed above it. Its destination belongs to that visible form.
      visibleLocation:
          router.routerDelegate.currentConfiguration.isNotEmpty &&
              router.routerDelegate.currentConfiguration.uri == state.uri
          ? router.state.uri
          : null,
      onboardingCompleted: ref.read(onboardingControllerProvider),
      selectedCitySlug: ref.read(selectedCityControllerProvider),
      splashSequenceDone: ref.read(splashGateProvider),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        // No transition: the splash is never navigated *to* by a person,
        // only passed through, and animating into it would make start-up
        // look slower than it is.
        builder: (context, state) {
          // **The portal has to open onto wherever this launch is going.**
          // It used to open onto the first-run flow unconditionally, which
          // is right exactly once per install: every later launch showed
          // the returning user the first intro slide through the portal
          // for a few frames, and then cut to the app. A launch screen
          // that shows you a screen you are not going to is worse than no
          // launch screen.
          //
          // Read, not watched: this builds once per launch and the answer
          // cannot change while the splash is on screen — completing
          // onboarding is what leaves it.
          final onboarded = ref.read(onboardingControllerProvider);
          final signedIn = ref.read(authControllerProvider).isAuthenticated;
          final city = ref.read(selectedCityControllerProvider);
          return Consumer(
            builder: (context, ref, behind) {
              // Recovery may arrive while the portal is opening. Avoid
              // exposing the city or account behind it before the redirect.
              final blocked = ref.watch(
                authControllerProvider.select(
                  (s) =>
                      s.requiresSecondFactor ||
                      s.requiresPasswordReset ||
                      s.needsRegistration,
                ),
              );
              return SplashScreen(behind: blocked ? null : behind);
            },
            child: onboarded || signedIn
                // Building the map behind the portal is not waste: it puts
                // the style parse and the first tiles inside the launch
                // animation instead of after it.
                ? (city == null
                      ? const CityCanvasScreen(inPortal: true)
                      : CityScreen(slug: city))
                : const FirstRunFlowScreen(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        // **No transition at all.** The launch screen has already been
        // showing this exact screen through the portal, so anything that
        // fades or scales here draws a second copy over the first and the
        // whole page appears twice, offset, for a few frames. The swap is
        // invisible precisely because both sides are identical.
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const FirstRunFlowScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.citySelect,
        // **No transition, for the same reason the onboarding route has
        // none.** The launch screen has been showing this exact screen
        // through the portal; fading and scaling a second copy over the
        // first draws the country twice, offset, for a fifth of a second.
        // The swap is invisible precisely because both sides are identical
        // — and the map's own opening descent then starts, once, on the
        // copy that is in front of somebody.
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: const CityCanvasScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.city,
        // No transition. The picker and the city are the same map at two
        // camera positions (§4), and a page animation between them would
        // draw one over the other for a few frames — the exact cut the
        // spec says this moment must not be.
        pageBuilder: (context, state) => NoTransitionPage(
          key: state.pageKey,
          child: CityScreen(
            slug: state.pathParameters[AppRoutes.citySlugParam]!,
          ),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.debugShowcase,
          pageBuilder: (context, state) => buildAppTransitionPage(
            key: state.pageKey,
            reducedMotion: context.reducedMotion,
            child: const ShowcaseHomeScreen(),
          ),
        ),
      GoRoute(
        path: AppRoutes.signIn,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: SignInScreen(
            returnTo: state.uri.queryParameters[AppRoutes.returnToParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.signUp,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: SignUpScreen(
            returnTo: state.uri.queryParameters[AppRoutes.returnToParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.phoneSignIn,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: PhoneSignInScreen(
            returnTo: state.uri.queryParameters[AppRoutes.returnToParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyCode,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: VerifyCodeScreen(
            consents: state.extra is VerificationConsent
                ? state.extra! as VerificationConsent
                : null,
            channel: VerificationChannel.fromWire(
              state.uri.queryParameters[AppRoutes.channelParam],
            ),
            destination:
                state.uri.queryParameters[AppRoutes.destinationParam] ?? '',
            purpose: VerificationPurpose.fromWire(
              state.uri.queryParameters[AppRoutes.purposeParam],
            ),
            returnTo: state.uri.queryParameters[AppRoutes.returnToParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.registration,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const RequiredConsentScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.secondFactor,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const SecondFactorScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.newPassword,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const NewPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: ForgotPasswordScreen(
            returnTo: state.uri.queryParameters[AppRoutes.returnToParam],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const SettingsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.legalDocument,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: LegalDocumentScreen(
            documentId: state.pathParameters['documentId']!,
          ),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.showcaseDetail,
          pageBuilder: (context, state) {
            final category = state.pathParameters['category']!;
            return buildAppTransitionPage(
              key: state.pageKey,
              reducedMotion: context.reducedMotion,
              child: ShowcaseDetailScreen(categorySlug: category),
            );
          },
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
