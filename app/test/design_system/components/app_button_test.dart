import 'package:citymate/core/theme/app_theme.dart';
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
