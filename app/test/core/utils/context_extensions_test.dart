import 'package:citymate/core/theme/app_color_scheme.dart';
import 'package:citymate/core/theme/app_typography.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('context.colors returns the AppColorScheme from Theme', (
    tester,
  ) async {
    final colorScheme = AppColorScheme.dark();
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [colorScheme]),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(capturedContext.colors, same(colorScheme));
  });

  testWidgets('context.typography returns the AppTypography from Theme', (
    tester,
  ) async {
    final typography = AppTypography.standard();
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [typography]),
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(capturedContext.typography, same(typography));
  });
}
