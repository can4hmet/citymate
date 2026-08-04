import 'package:citymate/core/routing/app_route_transitions.dart';
import 'package:citymate/core/routing/app_routes.dart';
import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_detail_screen.dart';
import 'package:citymate/features/showcase/presentation/screens/showcase_home_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'app_router.g.dart';

@riverpod
GoRouter appRouter(Ref ref) {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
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
}
