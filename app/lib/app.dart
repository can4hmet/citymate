import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/core/utils/performance_tier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CityMateApp extends ConsumerWidget {
  const CityMateApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeControllerProvider);

    // Above the router, not inside a screen. The governor is measuring the
    // device rather than a page, its verdict has to survive navigation, and
    // one instance sampling one stream of frame timings is the only way it
    // can be trusted — six screens each keeping their own tally would each
    // reach a different answer about the same phone. See [PerformanceTier].
    return PerformanceScope(
      child: MaterialApp.router(
        title: 'CityMate',
        debugShowCheckedModeBanner: false,
        themeMode: themeMode,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        routerConfig: router,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}
