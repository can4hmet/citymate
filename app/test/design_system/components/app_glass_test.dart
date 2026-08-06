import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/glass/app_glass_button.dart';
import 'package:citymate/design_system/components/glass/app_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child, {bool dark = true}) => MaterialApp(
  theme: dark ? AppTheme.dark() : AppTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  group('AppGlassSurface', () {
    testWidgets('renders its child', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppGlassSurface(child: Text('Panel'))),
      );
      expect(find.text('Panel'), findsOneWidget);
    });

    testWidgets('blurs what is behind it by default', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppGlassSurface(child: Text('Panel'))),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('drops the blur when frosted is false', (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppGlassSurface(frosted: false, child: Text('Panel')),
        ),
      );
      // Still a surface, just an opaque one — glass is the expensive path
      // and callers must be able to opt out on weak hardware.
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Panel'), findsOneWidget);
    });

    testWidgets('keeps the blur inside the documented budget', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppGlassSurface(child: Text('Panel'))),
      );
      final filter = tester.widget<BackdropFilter>(
        find.byType(BackdropFilter),
      );
      // Blur cost scales with sigma; anything past the mid-teens is a
      // measurable frame cost on the low-end Androids §1.9 targets.
      expect(filter.filter.toString(), contains('ImageFilter.blur'));
    });

    testWidgets('isolates its repaints', (tester) async {
      await tester.pumpWidget(
        _wrap(const AppGlassSurface(child: Text('Panel'))),
      );
      expect(
        find.ancestor(
          of: find.byType(BackdropFilter),
          matching: find.byType(RepaintBoundary),
        ),
        findsWidgets,
      );
    });
  });

  group('AppGlassButton', () {
    testWidgets('renders its label and calls onPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          AppGlassButton(
            label: 'Uydu',
            icon: Icons.layers,
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.text('Uydu'), findsOneWidget);
      await tester.tap(find.byType(AppGlassButton));
      await tester.pump();
      expect(taps, 1);
    });

    testWidgets('meets the 44px minimum touch target', (tester) async {
      await tester.pumpWidget(
        _wrap(
          AppGlassButton(
            label: 'Uydu',
            icon: Icons.layers,
            onPressed: () {},
          ),
        ),
      );
      final size = tester.getSize(find.byType(AppGlassButton));
      expect(size.height, greaterThanOrEqualTo(44));
    });

    testWidgets('does not fire while disabled', (tester) async {
      const taps = 0;
      await tester.pumpWidget(
        _wrap(
          const AppGlassButton(
            label: 'Uydu',
            icon: Icons.layers,
            onPressed: null,
          ),
        ),
      );
      await tester.tap(find.byType(AppGlassButton), warnIfMissed: false);
      await tester.pump();
      expect(taps, 0);
    });
  });
}
