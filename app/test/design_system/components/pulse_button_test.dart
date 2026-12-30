import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/core/utils/context_extensions.dart';
import 'package:citymate/design_system/components/controls/pulse_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance() + .05;
  final second = b.computeLuminance() + .05;
  return first > second ? first / second : second / first;
}

void main() {
  for (final dark in [false, true]) {
    testWidgets(
      'high contrast buttons remain legible while pressed, dark $dark',
      (t) async {
        const primary = 'Önbelleği temizle';
        await t.pumpWidget(
          MaterialApp(
            theme: dark
                ? AppTheme.dark(highContrast: true)
                : AppTheme.light(highContrast: true),
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2.16)),
                child: SizedBox(
                  width: 280,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PulseButton(label: primary, onPressed: () {}),
                      PulseButton(
                        label: 'Seç',
                        variant: PulseButtonVariant.secondary,
                        onPressed: () {},
                      ),
                      PulseButton(
                        label: 'Vazgeç',
                        variant: PulseButtonVariant.quiet,
                        onPressed: () {},
                      ),
                      const PulseButton(label: 'Kaydet', onPressed: null),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        final colors = t.element(find.text(primary)).colors;
        Finder button(String label) => find.widgetWithText(PulseButton, label);
        Color ink(String label) =>
            t.widget<Text>(find.text(label)).style!.color!;

        void checkPrimary() {
          expect(
            button(primary),
            paints..rrect(color: colors.brand, hasMaskFilter: false),
          );
          expect(button(primary), paintsExactlyCountTimes(#drawRect, 0));
          expect(
            _contrast(ink(primary), colors.brand),
            greaterThanOrEqualTo(7),
          );
        }

        checkPrimary();
        final gesture = await t.startGesture(t.getCenter(button(primary)));
        await t.pump(const Duration(milliseconds: 150));
        await t.pump(const Duration(milliseconds: 200));
        checkPrimary();
        await gesture.up();
        await t.pumpAndSettle();

        for (final label in ['Seç', 'Kaydet']) {
          expect(
            button(label),
            paints
              ..rrect(color: colors.surfaceMuted)
              ..rrect(
                style: PaintingStyle.stroke,
                color: label == 'Seç' ? colors.accent : colors.border,
              ),
          );
          expect(
            _contrast(ink(label), colors.surfaceMuted),
            greaterThanOrEqualTo(4.5),
          );
        }
        expect(
          _contrast(ink('Vazgeç'), colors.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('standard primary button keeps the gradient and glow', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: PulseButton(label: 'Devam', onPressed: () {}),
        ),
      ),
    );
    expect(find.byType(PulseButton), paints..rrect(hasMaskFilter: true));
    expect(find.byType(PulseButton), paintsExactlyCountTimes(#drawRRect, 3));
  });
}
