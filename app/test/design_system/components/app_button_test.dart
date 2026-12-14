import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/backdrop/grain_overlay.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders its label', (tester) async {
    await tester.pumpWidget(
      _wrap(AppButton(label: 'Devam Et', onPressed: () {})),
    );

    expect(find.text('Devam Et'), findsOneWidget);
  });

  testWidgets('primary label clears 4.5:1 across the textured gradient', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(AppButton(label: 'Devam Et', onPressed: () {})),
    );
    final label = DefaultTextStyle.of(tester.element(find.text('Devam Et')));
    final ink = label.style.color!.computeLuminance();
    final fill = tester
        .widgetList<DecoratedBox>(find.byType(DecoratedBox))
        .map((box) => box.decoration)
        .whereType<BoxDecoration>()
        .map((box) => box.gradient)
        .whereType<LinearGradient>()
        .single;
    final grain = tester.widget<GrainOverlay>(find.byType(GrainOverlay));
    // The brightest fleck over each stop bounds contrast for the sweep.
    for (final stop in fill.colors) {
      final background = Color.alphaBlend(
        Colors.white.withValues(alpha: grain.opacity),
        stop,
      );
      expect(
        (ink + .05) / (background.computeLuminance() + .05),
        greaterThanOrEqualTo(4.5),
        reason: 'Contrast over $stop',
      );
    }
  });

  testWidgets('announces one label and offers a tap only when ready', (
    tester,
  ) async {
    for (final loading in [false, true]) {
      await tester.pumpWidget(
        _wrap(
          AppButton(
            label: 'Devam Et',
            isLoading: loading,
            onPressed: () {},
          ),
        ),
      );
      expect(
        tester.getSemantics(find.byType(AppButton)),
        containsSemantics(
          label: 'Devam Et',
          isButton: true,
          hasTapAction: !loading,
        ),
      );
    }
  });

  testWidgets('calls onPressed when tapped while enabled', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(AppButton(label: 'Devam Et', onPressed: () => tapped = true)),
    );

    await tester.tap(find.byType(AppButton));
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('does not call onPressed when disabled', (tester) async {
    const tapped = false;
    await tester.pumpWidget(
      _wrap(
        const AppButton(
          label: 'Devam Et',
          onPressed: null,
        ),
      ),
    );

    await tester.tap(find.byType(AppButton), warnIfMissed: false);
    await tester.pump();

    expect(tapped, isFalse);
  });

  testWidgets('does not call onPressed while loading', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppButton(
          label: 'Devam Et',
          isLoading: true,
          onPressed: () => tapped = true,
        ),
      ),
    );

    await tester.tap(find.byType(AppButton), warnIfMissed: false);
    await tester.pump();

    expect(tapped, isFalse);
    // Label is hidden while the loading indicator is shown.
    expect(find.text('Devam Et'), findsNothing);
  });

  testWidgets('hit target is at least 44x44 logical pixels', (tester) async {
    await tester.pumpWidget(
      _wrap(AppButton(label: 'Devam Et', onPressed: () {})),
    );

    final size = tester.getSize(find.byType(AppButton));
    expect(size.width, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(44));
  });

  testWidgets('renders each variant without throwing', (tester) async {
    for (final variant in AppButtonVariant.values) {
      await tester.pumpWidget(
        _wrap(
          AppButton(label: 'Devam Et', variant: variant, onPressed: () {}),
        ),
      );
      await tester.pump();
      expect(find.text('Devam Et'), findsOneWidget);
    }
  });
}
