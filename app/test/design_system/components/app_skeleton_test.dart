import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/feedback/app_skeleton.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:skeletonizer/skeletonizer.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

Skeletonizer _findSkeletonizer(WidgetTester tester) => tester
    .widget<Skeletonizer>(find.byWidgetPredicate((w) => w is Skeletonizer));

void main() {
  testWidgets('enables skeleton painting when isLoading is true', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const AppSkeleton(isLoading: true, child: Text('İçerik'))),
    );

    expect(_findSkeletonizer(tester).enabled, isTrue);
  });

  testWidgets('disables skeleton painting when isLoading is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const AppSkeleton(isLoading: false, child: Text('İçerik'))),
    );

    expect(_findSkeletonizer(tester).enabled, isFalse);
  });

  testWidgets('always renders the real child in the tree', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppSkeleton(isLoading: true, child: Text('İçerik'))),
    );

    expect(find.text('İçerik'), findsOneWidget);
  });
}
