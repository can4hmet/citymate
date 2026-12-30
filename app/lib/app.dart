import 'package:citymate/core/auth/app_lock_gate.dart';
import 'package:citymate/core/routing/app_router.dart';
import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/theme/contrast_controller.dart';
import 'package:citymate/core/theme/text_size_controller.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CityMateApp extends ConsumerWidget {
  const CityMateApp({super.key, this.messengerKey});

  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeControllerProvider);
    final textSize = ref.watch(textSizeProvider);
    final contrast = ref.watch(contrastModeProvider);
    // Preserve the platform signal so Settings can distinguish an OS
    // request from a manual choice when the preference changes live.
    final enhanced =
        MediaQuery.highContrastOf(context) || contrast == ContrastMode.enhanced;

    return MaterialApp.router(
      title: 'CityMate',
      scaffoldMessengerKey: messengerKey,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(highContrast: enhanced),
      darkTheme: AppTheme.dark(highContrast: enhanced),
      routerConfig: router,
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      // **A tap on nothing puts the keyboard away, on every screen.**
      // Flutter does not do this for you: a keyboard raised by a text field
      // stays up until something takes the focus off it, so without this
      // every form in the app has half its content under a keyboard the
      // user has no obvious way to dismiss. Here rather than per screen,
      // because the one place it is guaranteed to be forgotten is a screen
      // added later.
      //
      // Translucent, so the tap still reaches whatever is underneath: a
      // button deeper in the tree wins the arena and this never steals a
      // press. It only ever fires for a tap nothing else wanted.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: textSize.apply(media.textScaler)),
          child: AppLockGate(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                final focus = FocusManager.instance.primaryFocus;
                if (focus != null && focus.hasFocus) focus.unfocus();
              },
              child: child,
            ),
          ),
        );
      },
    );
  }
}
