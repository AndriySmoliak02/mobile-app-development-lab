import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab_04/data/repositories/local_auth_repository.dart';
import 'package:lab_04/data/repositories/local_device_repository.dart';
import 'package:lab_04/data/storage/string_store.dart';
import 'package:lab_04/domain/models/user_account.dart';
import 'package:lab_04/domain/repositories/auth_repository.dart';
import 'package:lab_04/domain/repositories/device_repository.dart';
import 'package:lab_04/domain/services/mqtt_sensor_service.dart';
import 'package:lab_04/domain/services/network_status_service.dart';
import 'package:lab_04/main.dart';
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

class _FakeNetworkStatusService implements NetworkStatusService {
  final StreamController<bool> _statusController =
      StreamController<bool>.broadcast();
  bool internetAvailable = true;

  @override
  Future<bool> hasInternetAccess() async => internetAvailable;

  @override
  Stream<bool> get statusChanges => _statusController.stream;

  void setInternetAvailable(bool value) {
    internetAvailable = value;
    if (!_statusController.isClosed) {
      _statusController.add(value);
    }
  }

  Future<void> close() => _statusController.close();
}

class _FakeMqttSensorService implements MqttSensorService {
  final StreamController<SensorConnectionStatus> _statusController =
      StreamController<SensorConnectionStatus>.broadcast();
  final StreamController<SensorReading> _readingController =
      StreamController<SensorReading>.broadcast();
  int connectCount = 0;
  int disconnectCount = 0;

  bool get hasReadingListener => _readingController.hasListener;

  @override
  Stream<SensorConnectionStatus> get connectionStatuses =>
      _statusController.stream;

  @override
  Stream<SensorReading> get readings => _readingController.stream;

  @override
  Future<void> connect() async {
    connectCount += 1;
    if (!_statusController.isClosed) {
      _statusController.add(
        const SensorConnectionStatus(SensorConnectionState.connected),
      );
    }
  }

  @override
  Future<void> disconnect() async {
    disconnectCount += 1;
    if (!_statusController.isClosed) {
      _statusController.add(
        const SensorConnectionStatus(SensorConnectionState.disconnected),
      );
    }
  }

  void publish(String payload) {
    if (!_readingController.isClosed) {
      _readingController.add(
        SensorReading(payload: payload, receivedAt: DateTime.now()),
      );
    }
  }

  Future<void> close() async {
    await _statusController.close();
    await _readingController.close();
  }
}

void main() {
  late _MemoryStringStore preferences;
  late _MemoryStringStore secureStorage;
  late AuthRepository authRepository;
  late DeviceRepository deviceRepository;
  late _FakeNetworkStatusService networkStatusService;
  late _FakeMqttSensorService mqttSensorService;

  setUp(() {
    preferences = _MemoryStringStore();
    secureStorage = _MemoryStringStore();
    authRepository = LocalAuthRepository(preferences, secureStorage);
    deviceRepository = LocalDeviceRepository(preferences);
    networkStatusService = _FakeNetworkStatusService();
    mqttSensorService = _FakeMqttSensorService();
  });

  tearDown(() async {
    await networkStatusService.close();
    await mqttSensorService.close();
  });

  SmartHomeApp createApp({UserAccount? initialUser}) {
    return SmartHomeApp(
      authRepository: authRepository,
      deviceRepository: deviceRepository,
      networkStatusService: networkStatusService,
      mqttSensorService: mqttSensorService,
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
      expect(find.text('Вийти з акаунта?'), findsOneWidget);
      await _tapText(tester, 'Скасувати');
      expect(find.text('andrii@example.com'), findsOneWidget);
      await _tapText(tester, 'Вийти');
      await tester.tap(find.text('Вийти').last);
      await tester.pumpAndSettle();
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

  testWidgets('login is blocked when there is no internet access', (
    WidgetTester tester,
  ) async {
    networkStatusService.internetAvailable = false;
    await tester.pumpWidget(createApp());

    await _enterField(tester, 0, 'andrii@example.com');
    await _enterField(tester, 1, 'secret123');
    await _tapText(tester, 'Увійти');

    expect(
      find.text('Для входу потрібне активне інтернет-з’єднання.'),
      findsOneWidget,
    );
    expect(find.text('Ваш дім — під контролем'), findsOneWidget);
  });

  testWidgets('offline auto-login shows warning and skips MQTT connection', (
    WidgetTester tester,
  ) async {
    final UserAccount user = await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'andrii@example.com',
      password: 'secret123',
    );
    networkStatusService.internetAvailable = false;

    await tester.pumpWidget(createApp(initialUser: user));
    await tester.pumpAndSettle();

    expect(find.text('Доброго дня, Андрій Смоляк!'), findsOneWidget);
    expect(
      find.text('Немає інтернет-з’єднання. MQTT-дані тимчасово недоступні.'),
      findsOneWidget,
    );
    expect(mqttSensorService.connectCount, 0);
  });

  testWidgets('dashboard reacts to live internet status changes', (
    WidgetTester tester,
  ) async {
    final UserAccount user = await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'andrii@example.com',
      password: 'secret123',
    );

    await tester.pumpWidget(createApp(initialUser: user));
    await tester.pumpAndSettle();
    expect(mqttSensorService.connectCount, 1);

    networkStatusService.setInternetAvailable(false);
    await tester.pumpAndSettle();
    expect(
      find.text('Немає інтернет-з’єднання. MQTT-дані тимчасово недоступні.'),
      findsOneWidget,
    );
    expect(mqttSensorService.disconnectCount, greaterThan(0));

    networkStatusService.setInternetAvailable(true);
    await tester.pumpAndSettle();
    expect(
      find.text('Немає інтернет-з’єднання. MQTT-дані тимчасово недоступні.'),
      findsNothing,
    );
    expect(mqttSensorService.connectCount, 2);
  });

  testWidgets('MQTT readings are displayed on the dashboard', (
    WidgetTester tester,
  ) async {
    final UserAccount user = await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'andrii@example.com',
      password: 'secret123',
    );

    await tester.pumpWidget(createApp(initialUser: user));
    await tester.pumpAndSettle();
    expect(mqttSensorService.hasReadingListener, isTrue);
    mqttSensorService.publish('22.6 °C');
    await tester.pumpAndSettle();

    expect(find.text('22.6 °C'), findsOneWidget);
    expect(mqttSensorService.connectCount, 1);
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
