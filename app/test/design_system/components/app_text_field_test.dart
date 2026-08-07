import 'package:citymate/core/theme/app_theme.dart';
import 'package:citymate/design_system/components/inputs/app_text_field.dart';
import 'package:citymate/design_system/icons/app_icons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark(),
    home: Scaffold(body: child),
  );
}

String? _requiredEmailValidator(String? value) {
  if (value == null || value.isEmpty) return 'E-posta gerekli';
  if (!value.contains('@')) return 'Geçerli bir e-posta girin';
  return null;
}

void main() {
  testWidgets('renders its label', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppTextField(label: 'E-posta')),
    );

    expect(find.text('E-posta'), findsOneWidget);
  });

  testWidgets('shows the validator error live while typing', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppTextField(
          label: 'E-posta',
          validator: _requiredEmailValidator,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'gecersiz');
    await tester.pump();

    expect(find.text('Geçerli bir e-posta girin'), findsOneWidget);
  });

  testWidgets('clears the error once the value becomes valid', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const AppTextField(
          label: 'E-posta',
          validator: _requiredEmailValidator,
        ),
      ),
    );

    await tester.enterText(find.byType(TextField), 'gecersiz');
    await tester.pump();
    expect(find.text('Geçerli bir e-posta girin'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'gecerli@example.com');
    await tester.pump();
    expect(find.text('Geçerli bir e-posta girin'), findsNothing);
  });

  testWidgets('shows helper text when there is no error', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const AppTextField(
          label: 'E-posta',
          helperText: 'Sadece bildirimler için kullanılır',
        ),
      ),
    );

    expect(find.text('Sadece bildirimler için kullanılır'), findsOneWidget);
  });

  testWidgets('is disabled when enabled is false', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppTextField(label: 'E-posta', enabled: false)),
    );

    final textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.enabled, isFalse);
  });

  testWidgets('obscure toggle switches visibility', (tester) async {
    await tester.pumpWidget(
      _wrap(const AppTextField(label: 'Şifre', obscureText: true)),
    );

    var textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.obscureText, isTrue);

    await tester.tap(find.byIcon(AppIcons.reveal));
    await tester.pump();

    textField = tester.widget<TextField>(find.byType(TextField));
    expect(textField.obscureText, isFalse);
  });
}
