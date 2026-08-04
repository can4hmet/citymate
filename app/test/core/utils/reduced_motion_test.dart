import 'package:citymate/core/utils/reduced_motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('context.reducedMotion is true when the system disables '
      'animations', (tester) async {
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(capturedContext.reducedMotion, isTrue);
  });

  testWidgets('context.reducedMotion is false by default', (tester) async {
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Builder(
          builder: (context) {
            capturedContext = context;
            return const SizedBox();
          },
        ),
      ),
    );

    expect(capturedContext.reducedMotion, isFalse);
  });
}
