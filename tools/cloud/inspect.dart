import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:citymate/app.dart';
import 'package:citymate/core/theme/theme_mode_controller.dart';
import 'package:citymate/design_system/motion/ambient_motion.dart';
import 'package:citymate/features/auth/application/auth_controller.dart';
import 'package:citymate/features/auth/data/supabase_auth_repository.dart';
import 'package:citymate/features/onboarding/domain/onboarding_slide.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('CityMate local onboarding', (tester) async {
    const dir = '/workspace/cm-tools/view';
    const check = String.fromEnvironment('INSPECT_MODE') == '--check';
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    AmbientMotion.debugStill = true;
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    late SupabaseClient client;
    late SupabaseAuthRepository auth;
    await tester.runAsync(() async {
      final manifest =
          jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
      for (final family in manifest) {
        final loader = FontLoader(family['family'] as String);
        final assets = {
          for (final font in family['fonts'] as List) font['asset'] as String,
        };
        for (final asset in assets) {
          loader.addFont(rootBundle.load(asset));
        }
        await loader.load();
      }
      client = SupabaseClient(
        const String.fromEnvironment('SUPABASE_URL'),
        const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY'),
      );
      auth = SupabaseAuthRepository(client);
    });
    final key = GlobalKey();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authRepositoryProvider.overrideWithValue(auth),
        ],
        child: RepaintBoundary(key: key, child: const CityMateApp()),
      ),
    );
    var n = 0;
    Future<void> frame() async {
      await tester.pumpAndSettle();
      final surface =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await surface.toImage(pixelRatio: 2);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        File('$dir/taking').writeAsBytesSync(bytes!.buffer.asUint8List());
        File('$dir/taking').renameSync('$dir/frame-${++n}.png');
      });
    }

    try {
      await frame();
      if (check) {
        for (var i = 0; i < onboardingSlides.length; i++) {
          if (i > 0) {
            await tester.drag(find.byType(PageView), const Offset(-335, 0));
            await frame();
          }
          expect(find.text(onboardingSlides[i].title), findsOneWidget);
          for (final ms in [800, 1900]) {
            await tester.pump(Duration(milliseconds: ms));
            if (i == 0 && ms == 1900) {
              // Pin the same selection as the handover image despite autoplay.
              await tester.pumpAndSettle();
              await tester.tap(find.bySemanticsLabel(RegExp('^Kahve Durağı,')));
            }
            await frame();
          }
        }
        for (final label in ['Hadi başlayalım', 'Koyu', 'Devam edin']) {
          await tester.tap(find.text(label));
          await frame();
          if (label == 'Koyu') expect(prefs.getString('theme_mode'), 'dark');
        }
        expect(find.text('Bildirimlere izin verin'), findsOneWidget);
        expect(n, 15);
      } else {
        while (true) {
          final command = await tester.runAsync(() async {
            final file = File('$dir/next');
            while (!file.existsSync()) {
              await Future<void>.delayed(const Duration(milliseconds: 150));
            }
            final input = file.readAsStringSync().trim().split(' ');
            file.deleteSync();
            return input;
          });
          if (command == null || command.first == 'stop') break;
          Offset point(int i) =>
              Offset(double.parse(command[i]), double.parse(command[i + 1]));
          switch (command.first) {
            case 'drag':
              await tester.dragFrom(point(1), point(3));
            case 'tap':
              await tester.tapAt(point(1));
            case 'wait':
              await tester.pump(const Duration(seconds: 3));
          }
          await frame();
        }
      }
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await auth.dispose();
        await client.dispose();
      });
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}
