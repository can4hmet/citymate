import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/cards/app_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders its child', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppCard(child: Text('Kart içeriği'))),
    );

    expect(find.text('Kart içeriği'), findsOneWidget);
  });

  testWidgets('calls onTap when tapped and onTap is provided', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppCard(onTap: () => tapped = true, child: const Text('Kart')),
      ),
    );

    await tester.tap(find.byType(AppCard));
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('is not tappable when onTap is null', (tester) async {
    await tester.pumpWidget(_wrap(const AppCard(child: Text('Kart'))));

    expect(find.byType(InkWell), findsNothing);
  });

  testWidgets('renders an accent bar when accentColor is provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppCard(
          accentColor: Colors.teal,
          child: Text('Kart'),
        ),
      ),
    );

    expect(find.byKey(const ValueKey('app-card-accent-bar')), findsOneWidget);
  });

  testWidgets('renders no accent bar by default', (tester) async {
    await tester.pumpWidget(_wrap(const AppCard(child: Text('Kart'))));

    expect(find.byKey(const ValueKey('app-card-accent-bar')), findsNothing);
  });
}
