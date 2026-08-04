import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/feedback/app_empty_state.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('renders title and message', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppEmptyState(
          variant: AppEmptyStateVariant.empty,
          title: 'Henüz favori yok',
          message: 'Beğendiğin işletmeleri favorilere ekle.',
        ),
      ),
    );

    expect(find.text('Henüz favori yok'), findsOneWidget);
    expect(
      find.text('Beğendiğin işletmeleri favorilere ekle.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the offline icon for the offline variant', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppEmptyState(
          variant: AppEmptyStateVariant.offline,
          title: 'İnternet yok',
        ),
      ),
    );

    expect(find.byIcon(AppIcons.emptyOffline), findsOneWidget);
  });

  testWidgets('shows the error icon for the error variant', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppEmptyState(
          variant: AppEmptyStateVariant.error,
          title: 'Bir şeyler ters gitti',
        ),
      ),
    );

    expect(find.byIcon(AppIcons.emptyError), findsOneWidget);
  });

  testWidgets('renders an action button and calls onAction when tapped', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      _wrap(
        AppEmptyState(
          variant: AppEmptyStateVariant.error,
          title: 'Bir şeyler ters gitti',
          actionLabel: 'Tekrar dene',
          onAction: () => tapped = true,
        ),
      ),
    );

    await tester.tap(find.text('Tekrar dene'));
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('renders no action button when none is provided', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppEmptyState(
          variant: AppEmptyStateVariant.empty,
          title: 'Henüz yorum yok',
        ),
      ),
    );

    expect(find.byType(ElevatedButton), findsNothing);
  });
}
