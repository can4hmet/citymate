/// Route path constants. Only two routes exist this increment, so no
/// typed-route codegen (go_router_builder) — plain path strings are
/// simpler until there are enough routes to justify it.
abstract final class AppRoutes {
  const AppRoutes._();
  static const String home = '/';
  static const String showcaseDetail = '/showcase/:category';

  static String showcaseDetailPath(String category) => '/showcase/$category';
}
