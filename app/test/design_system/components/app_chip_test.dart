import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/chips/app_chip.dart';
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
      _wrap(
        AppChip(label: 'Eczane', selected: false, onSelected: (_) {}),
      ),
    );

    expect(find.text('Eczane'), findsOneWidget);
  });

  testWidgets('calls onSelected with the toggled value on tap', (
    tester,
  ) async {
    bool? received;
    await tester.pumpWidget(
      _wrap(
        AppChip(
          label: 'Eczane',
          selected: false,
          onSelected: (value) => received = value,
        ),
      ),
    );

    await tester.tap(find.byType(AppChip));
    await tester.pump();

    expect(received, isTrue);
  });

  testWidgets('does not call onSelected when disabled', (tester) async {
    var called = false;
    await tester.pumpWidget(
      _wrap(
        AppChip(
          label: 'Eczane',
          selected: false,
          enabled: false,
          onSelected: (_) => called = true,
        ),
      ),
    );

    await tester.tap(find.byType(AppChip), warnIfMissed: false);
    await tester.pump();

    expect(called, isFalse);
  });

  testWidgets('hit target is at least 44px tall', (tester) async {
    await tester.pumpWidget(
      _wrap(
        AppChip(label: 'Eczane', selected: false, onSelected: (_) {}),
      ),
    );

    final size = tester.getSize(find.byType(AppChip));
    expect(size.height, greaterThanOrEqualTo(44));
  });
}
