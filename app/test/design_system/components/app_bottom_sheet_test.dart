import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/buttons/app_button.dart';
import 'package:citymate/design_system/components/sheets/app_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('displays the builder content when opened', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              label: 'Aç',
              onPressed: () => showAppBottomSheet<void>(
                context: context,
                builder: (_) => const Text('Panel içeriği'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();

    expect(find.text('Panel içeriği'), findsOneWidget);
  });

  testWidgets('resolves with the value passed to Navigator.pop', (
    tester,
  ) async {
    String? result;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              label: 'Aç',
              onPressed: () async {
                result = await showAppBottomSheet<String>(
                  context: context,
                  builder: (sheetContext) => AppButton(
                    label: 'Seç',
                    onPressed: () => Navigator.of(sheetContext).pop('metro'),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Seç'));
    await tester.pumpAndSettle();

    expect(result, 'metro');
  });
}
