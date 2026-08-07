import 'package:citymate/core/routing/app_route_transitions.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/routing/auth_redirect.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/domain/auth_state.dart';
import 'package:citymate/features/auth/presentation/screens/splash_screen.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_home_screen.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  // The router is built once and then *notified* of auth changes, rather
  // than rebuilt by watching the state. Rebuilding a GoRouter throws away
  // the navigation stack, so a token refresh would silently drop the user
  // back to the first screen.
  final authChanged = ValueNotifier<AuthState>(const AuthState.unknown());
  ref
    ..listen<AuthState>(
      authControllerProvider,
      (_, next) => authChanged.value = next,
      fireImmediately: true,
    )
    ..onDispose(authChanged.dispose);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authChanged,
    redirect: (context, state) => resolveAuthRedirect(
      state: ref.read(authControllerProvider),
      location: state.uri.toString(),
    ),
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        // No transition: the splash is never navigated *to* by a person,
        // only passed through, and animating into it would make start-up
        // look slower than it is.
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        pageBuilder: (context, state) => buildAppTransitionPage(
          key: state.pageKey,
          reducedMotion: context.reducedMotion,
          child: const ShowcaseHomeScreen(),
        ),
      ),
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
