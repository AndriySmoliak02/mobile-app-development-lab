import 'package:flutter_test/flutter_test.dart';
import 'package:lab_03/data/repositories/local_auth_repository.dart';
import 'package:lab_03/data/repositories/local_device_repository.dart';
import 'package:lab_03/data/storage/string_store.dart';
import 'package:lab_03/domain/models/user_account.dart';
import 'package:lab_03/domain/repositories/auth_repository.dart';
import 'package:lab_03/domain/repositories/device_repository.dart';
import 'package:lab_03/main.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryStringStore implements StringStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  late _MemoryStringStore preferences;
  late _MemoryStringStore secureStorage;
  late AuthRepository authRepository;
  late DeviceRepository deviceRepository;

  setUp(() {
    preferences = _MemoryStringStore();
    secureStorage = _MemoryStringStore();
    authRepository = LocalAuthRepository(preferences, secureStorage);
    deviceRepository = LocalDeviceRepository(preferences);
  });

  SmartHomeApp createApp({UserAccount? initialUser}) {
    return SmartHomeApp(
      authRepository: authRepository,
      deviceRepository: deviceRepository,
      initialUser: initialUser,
    );
  }

  for (final MapEntry<String, Size> viewport in <String, Size>{
    'small phone': const Size(320, 568),
    'phone': const Size(375, 812),
    'tablet': const Size(768, 1024),
    'wide tablet': const Size(1024, 768),
  }.entries) {
    testWidgets('registration and navigation fit ${viewport.key}', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = viewport.value;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(createApp());
      expect(find.text('Ваш дім — під контролем'), findsOneWidget);

      await _tapText(tester, 'Створити акаунт');
      expect(find.text('Реєстрація'), findsOneWidget);
      await _enterField(tester, 0, 'Андрій Смоляк');
      await _enterField(tester, 1, 'andrii@example.com');
      await _enterField(tester, 2, 'secret123');
      await _tapText(tester, 'Створити обліковий запис');

      expect(find.text('Доброго дня, Андрій Смоляк!'), findsOneWidget);
      await _tapText(tester, 'Термостат');
      expect(find.text('Поточний стан'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Профіль'));
      await tester.pumpAndSettle();
      expect(find.text('andrii@example.com'), findsOneWidget);
      await _tapText(tester, 'Вийти');
      expect(find.text('Увійти'), findsOneWidget);
    });
  }

  testWidgets('device create, edit, delete and restart persist data', (
    WidgetTester tester,
  ) async {
    final UserAccount user = await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'andrii@example.com',
      password: 'secret123',
    );
    await tester.pumpWidget(createApp(initialUser: user));
    await tester.pumpAndSettle();

    await _tapText(tester, 'Додати пристрій');
    await _enterField(tester, 0, 'Датчик');
    await _enterField(tester, 1, 'Балкон');
    await _enterField(tester, 2, 'Контроль температури.');
    await _enterField(tester, 3, '18°');
    await _tapText(tester, 'Додати');
    expect(find.text('Датчик'), findsOneWidget);

    final Finder editMenu = find.byTooltip('Дії з пристроєм').last;
    await tester.ensureVisible(editMenu);
    await tester.tap(editMenu);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Редагувати');
    await _enterField(tester, 0, 'Датчик балкона');
    await _tapText(tester, 'Зберегти');
    expect(find.text('Датчик балкона'), findsOneWidget);

    final UserAccount? restoredUser = await authRepository.currentUser();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(createApp(initialUser: restoredUser));
    await tester.pumpAndSettle();
    expect(find.text('Датчик балкона'), findsOneWidget);

    final Finder deleteMenu = find.byTooltip('Дії з пристроєм').last;
    await tester.ensureVisible(deleteMenu);
    await tester.tap(deleteMenu);
    await tester.pumpAndSettle();
    await _tapText(tester, 'Видалити');
    await _tapText(tester, 'Видалити');
    expect(find.text('Датчик балкона'), findsNothing);
  });

  testWidgets('wrong password displays an error and stays on login', (
    WidgetTester tester,
  ) async {
    await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'andrii@example.com',
      password: 'secret123',
    );
    await authRepository.signOut();
    await tester.pumpWidget(createApp());

    await _enterField(tester, 0, 'andrii@example.com');
    await _enterField(tester, 1, 'wrongpass');
    await _tapText(tester, 'Увійти');

    expect(
      find.text('Електронна пошта або пароль неправильні.'),
      findsOneWidget,
    );
    expect(find.text('Ваш дім — під контролем'), findsOneWidget);
  });

  testWidgets('registration blocks invalid name and short password', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(createApp());
    await _tapText(tester, 'Створити акаунт');
    await _enterField(tester, 0, 'Андрій7');
    await _enterField(tester, 1, 'andrii@example.com');
    await _enterField(tester, 2, 'short7');
    await _tapText(tester, 'Створити обліковий запис');

    expect(find.text('Ім’я не повинно містити цифри'), findsOneWidget);
    expect(
      find.text('Пароль має містити щонайменше 8 символів'),
      findsOneWidget,
    );
    expect(find.text('Реєстрація'), findsOneWidget);
  });
}

Future<void> _enterField(WidgetTester tester, int index, String value) async {
  final Finder field = find.byType(TextFormField).at(index);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

Future<void> _tapText(WidgetTester tester, String label) async {
  final Finder target = find.text(label).first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}
