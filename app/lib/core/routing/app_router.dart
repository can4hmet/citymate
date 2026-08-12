import 'package:citymate/core/routing/app_route_transitions.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/application/splash_gate.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/screens/account_screen.dart';
import 'package:citymate/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_in_screen.dart';
import 'package:citymate/features/auth/presentation/screens/sign_up_screen.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:citymate/features/auth/presentation/screens/verify_email_screen.dart';
import 'package:citymate/features/home/presentation/screens/home_screen.dart';
import 'package:citymate/features/legal/presentation/legal_document_screen.dart';
import 'package:citymate/features/onboarding/application/onboarding_controller.dart';
import 'package:citymate/features/onboarding/presentation/screens/first_run_flow_screen.dart';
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

  final splashChanged = ValueNotifier<bool>(ref.read(splashGateProvider));
  ref
    ..listen<bool>(splashGateProvider, (_, next) => splashChanged.value = next)
    ..onDispose(splashChanged.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: Listenable.merge([
      authChanged,
      onboardingChanged,
      splashChanged,
    ]),
    redirect: (context, state) => resolveAuthRedirect(
      state: ref.read(authControllerProvider),
      location: state.uri.toString(),
      onboardingCompleted: ref.read(onboardingControllerProvider),
      splashSequenceDone: ref.read(splashGateProvider),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        // No transition: the splash is never navigated *to* by a person,
        // only passed through, and animating into it would make start-up
        // look slower than it is.
        builder: (context, state) => const SplashScreen(
          // The portal opens onto the first-run flow, which is where
          // every launch that reaches this screen is heading.
          behind: FirstRunFlowScreen(),
        ),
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
        path: AppRoutes.home,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const HomeScreen(),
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
          child: const SignUpScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.verifyEmail,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: VerifyEmailScreen(
            email: state.uri.queryParameters[AppRoutes.emailParam] ?? '',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const ForgotPasswordScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.account,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const AccountScreen(),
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
});
