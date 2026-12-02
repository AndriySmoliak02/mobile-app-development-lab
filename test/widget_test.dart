import 'package:flutter_test/flutter_test.dart';
import 'package:lab_2_1/main.dart';
import 'package:material_ui/material_ui.dart';

const Map<String, Size> _viewports = <String, Size>{
  'small phone': Size(320, 568),
  'phone': Size(375, 812),
  'tablet': Size(768, 1024),
  'wide tablet': Size(1024, 768),
};

Future<void> _tapText(WidgetTester tester, String label) async {
  final Finder target = find.text(label);
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

void main() {
  for (final MapEntry<String, Size> viewport in _viewports.entries) {
    testWidgets('navigation fits ${viewport.key}', (WidgetTester tester) async {
      tester.view.physicalSize = viewport.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const SmartHomeApp());
      expect(find.text('Безпека оселі під контролем'), findsOneWidget);

      await _tapText(tester, 'Створити акаунт');
      expect(find.text('Реєстрація'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), 'Андрій');
      await tester.enterText(
        find.byType(TextFormField).at(1),
        'andrii@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
      await _tapText(tester, 'Створити обліковий запис');

      expect(find.text('SafeHome'), findsOneWidget);
      await _tapText(tester, 'Датчик диму');
      expect(find.text('Показники датчика'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Профіль'));
      await tester.pumpAndSettle();
      await _tapText(tester, 'Вийти');
      expect(find.text('Увійти'), findsOneWidget);
    });
  }

  testWidgets('dashboard can add a sensor with the plus button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartHomeApp());
    await _tapText(tester, 'Створити акаунт');
    await tester.enterText(find.byType(TextFormField).at(0), 'Андрій');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'andrii@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(2), 'secret123');
    await _tapText(tester, 'Створити обліковий запис');

    await tester.tap(find.byTooltip('Додати датчик'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Додати датчик'),
      ),
      findsOneWidget,
    );

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Датчик руху в гаражі',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'Гараж');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'Виявляє рух у гаражі.',
    );
    await tester.enterText(find.byType(TextFormField).at(3), 'Руху немає');
    await _tapText(tester, 'Зберегти датчик');

    expect(find.text('Датчик руху в гаражі'), findsOneWidget);
    expect(find.text('5 з 6'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('Тривога'), findsOneWidget);
  });

  testWidgets('login validates email and password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartHomeApp());

    await tester.enterText(find.byType(TextFormField).at(0), 'invalid-email');
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await _tapText(tester, 'Увійти');

    expect(find.text('Введіть коректну електронну пошту'), findsOneWidget);
    expect(
      find.text('Пароль має містити щонайменше 6 символів'),
      findsOneWidget,
    );
    expect(find.text('Безпека оселі під контролем'), findsOneWidget);
  });

  testWidgets('registration validates required fields', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SmartHomeApp());
    await _tapText(tester, 'Створити акаунт');
    await _tapText(tester, 'Створити обліковий запис');

    expect(find.text('Введіть ім’я'), findsOneWidget);
    expect(find.text('Введіть електронну пошту'), findsOneWidget);
    expect(find.text('Введіть пароль'), findsOneWidget);
    expect(find.text('Реєстрація'), findsOneWidget);
  });
}
