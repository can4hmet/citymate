import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/navigation/app_top_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders its title', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(appBar: AppTopBar(title: 'Vitrin')),
      ),
    );

    expect(find.text('Vitrin'), findsOneWidget);
  });

  testWidgets('renders provided actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          appBar: AppTopBar(
            title: 'Vitrin',
            actions: [
              IconButton(icon: const Icon(Icons.abc), onPressed: () {}),
            ],
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.abc), findsOneWidget);
  });

  testWidgets('shows a back button when the route can be popped', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          appBar: const AppTopBar(title: 'Ana Sayfa'),
          body: Builder(
            builder: (context) => AppButton(
              label: 'Detaya git',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(
                    appBar: AppTopBar(title: 'Detay'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Detaya git'));
    await tester.pumpAndSettle();

    expect(find.byType(BackButton), findsOneWidget);
  });
}
