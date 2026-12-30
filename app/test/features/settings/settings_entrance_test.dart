import 'package:citymate/features/settings/presentation/widgets/settings_entrance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const key = ValueKey('content');
  final content = find.byKey(key);
  double offset(WidgetTester tester) => tester.getTopLeft(content).dy;
  double opacity(WidgetTester tester) =>
      tester.widget<Opacity>(find.byType(Opacity)).opacity;

  Widget view({bool reduced = false, bool keyboard = false, Widget? child}) =>
      MediaQuery(
        data: MediaQueryData(
          disableAnimations: reduced,
          viewInsets: EdgeInsets.only(bottom: keyboard ? 280 : 0),
        ),
        child: SettingsEntrance(
          child: SizedBox(key: key, child: child),
        ),
      );

  testWidgets('settings lift six pixels once in 240 ms and then stay idle', (
    tester,
  ) async {
    await tester.pumpWidget(view());
    expect(offset(tester), 6);
    expect(opacity(tester), inExclusiveRange(.5, 1));
    await tester.pump(const Duration(milliseconds: 120));
    expect(offset(tester), inExclusiveRange(0, 3));
    expect(opacity(tester), inExclusiveRange(.8, 1));
    await tester.pump(const Duration(milliseconds: 120));
    expect(offset(tester), 0);
    expect(opacity(tester), 1);
    // Flutter retires the ticker on the first frame past the duration.
    await tester.pump(const Duration(milliseconds: 16));
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('reduced motion starts settled, without a ticker', (
    tester,
  ) async {
    await tester.pumpWidget(view(reduced: true));
    expect(offset(tester), 0);
    expect(opacity(tester), 1);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets(
    'rebuilds keep focus and reducing motion ends the entrance permanently',
    (tester) async {
      final focus = FocusNode();
      final revision = ValueNotifier<int>(0);
      addTearDown(focus.dispose);
      addTearDown(revision.dispose);
      await tester.pumpWidget(
        ValueListenableBuilder(
          valueListenable: revision,
          builder: (context, value, _) => Theme(
            data: value.isEven ? ThemeData.light() : ThemeData.dark(),
            child: view(
              keyboard: value.isOdd,
              reduced: value == 2,
              child: Focus(
                focusNode: focus,
                child: SizedBox(width: value.toDouble()),
              ),
            ),
          ),
        ),
      );
      focus.requestFocus();
      await tester.pump(const Duration(milliseconds: 80));
      final midway = offset(tester);
      expect(midway, inExclusiveRange(0, 6));
      revision.value = 1;
      await tester.pump();
      expect(offset(tester), midway);
      revision.value = 2;
      await tester.pump();
      expect(offset(tester), 0);
      expect(opacity(tester), 1);
      revision.value = 3;
      await tester.pump();
      expect(offset(tester), 0);
      expect(focus.hasPrimaryFocus, isTrue);
      expect(tester.binding.hasScheduledFrame, isFalse);
    },
  );
}
