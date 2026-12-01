import 'dart:async';

import 'package:flutter_app/domain/exceptions/api_exception.dart';
import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/ui/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/mocks.dart';

void main() {
  late MockRoutineRepository mockRoutineRepository;
  late MockConnectivityService mockConnectivityService;
  late MockMqttService mockMqttService;

  setUpAll(() {
    registerFallbackValue(FakeRoutine());
  });

  setUp(() {
    mockRoutineRepository = MockRoutineRepository();
    mockConnectivityService = MockConnectivityService();
    mockMqttService = MockMqttService();
    when(() => mockConnectivityService.hasConnection())
        .thenAnswer((_) async => true);
    when(() => mockConnectivityService.onConnectivityChanged)
        .thenAnswer((_) => const Stream<bool>.empty());
    stubMockMqttService(mockMqttService);
  });

  Future<void> pumpHomeScreen(
    WidgetTester tester, {
    List<Routine> routines = const [],
  }) async {
    when(() => mockRoutineRepository.getAllRoutines())
        .thenAnswer((_) async => routines);

    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(
          routineRepository: mockRoutineRepository,
          connectivityService: mockConnectivityService,
          mqttService: mockMqttService,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> selectDrawerTab(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  group('HomeScreen CRUD Widget Tests', () {
    testWidgets(
      'Shows empty state when no routines exist without seeding defaults',
      (WidgetTester tester) async {
        await pumpHomeScreen(tester);

        expect(find.text('No routines yet. Tap + to add one.'), findsOneWidget);
        verifyNever(() => mockRoutineRepository.addRoutine(any()));
      },
    );

    testWidgets('Displays loaded routines on RoutineCard', (
      WidgetTester tester,
    ) async {
      await pumpHomeScreen(tester, routines: const [testRoutine]);

      expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
      expect(find.text('Lights ON, Coffee Maker ON'), findsOneWidget);
      expect(find.text('Edit'), findsOneWidget);
      expect(find.text('Delete'), findsOneWidget);
      expect(find.byType(Switch), findsOneWidget);
    });

    testWidgets('Toggles routine active switch and persists update', (
      WidgetTester tester,
    ) async {
      when(() => mockRoutineRepository.updateRoutine(any()))
          .thenAnswer((_) async {});

      await pumpHomeScreen(tester, routines: const [testRoutine]);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      verify(
        () => mockRoutineRepository.updateRoutine(
          any(
            that: isA<Routine>()
                .having((r) => r.id, 'id', '1')
                .having((r) => r.isActive, 'isActive', isFalse),
          ),
        ),
      ).called(1);

      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isFalse);
    });

    testWidgets('Blocks creating routine when form fields are invalid', (
      WidgetTester tester,
    ) async {
      await pumpHomeScreen(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
      await tester.pump();

      expect(find.text('Please enter a routine title'), findsOneWidget);
      expect(find.text('Please pick a time'), findsOneWidget);
      expect(find.text('Please enter routine actions'), findsOneWidget);
      verifyNever(() => mockRoutineRepository.addRoutine(any()));
    });

    testWidgets('Creates routine using time picker and appends it to list', (
      WidgetTester tester,
    ) async {
      when(() => mockRoutineRepository.addRoutine(any()))
          .thenAnswer((_) async {});

      await pumpHomeScreen(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Night Lock',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Actions / Description'),
        'Lock all doors',
      );
      await tester.tap(find.widgetWithText(TextFormField, 'Time'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ElevatedButton, 'Add'));
      await tester.pumpAndSettle();

      verify(
        () => mockRoutineRepository.addRoutine(
          any(
            that: isA<Routine>()
                .having((r) => r.title, 'title', 'Night Lock')
                .having((r) => r.subtitle, 'subtitle', 'Lock all doors')
                .having((r) => r.time.isNotEmpty, 'has time', isTrue),
          ),
        ),
      ).called(1);

      expect(find.textContaining('Night Lock'), findsOneWidget);
      expect(find.text('Lock all doors'), findsOneWidget);
    });

    testWidgets('Edits an existing routine and updates UI', (
      WidgetTester tester,
    ) async {
      when(() => mockRoutineRepository.updateRoutine(any()))
          .thenAnswer((_) async {});

      await pumpHomeScreen(tester, routines: const [testRoutine]);

      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Routine'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Title'),
        'Early Wakeup',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Actions / Description'),
        'Coffee ON',
      );
      await tester.tap(find.widgetWithText(ElevatedButton, 'Save'));
      await tester.pumpAndSettle();

      verify(
        () => mockRoutineRepository.updateRoutine(
          any(
            that: isA<Routine>()
                .having((r) => r.id, 'id', '1')
                .having((r) => r.title, 'title', 'Early Wakeup')
                .having((r) => r.subtitle, 'subtitle', 'Coffee ON')
                .having((r) => r.time, 'time', '07:00 AM'),
          ),
        ),
      ).called(1);

      expect(find.text('07:00 AM - Early Wakeup'), findsOneWidget);
      expect(find.text('Coffee ON'), findsOneWidget);
    });

    testWidgets(
      'Does not delete routine when confirmation dialog is cancelled',
      (WidgetTester tester) async {
        await pumpHomeScreen(tester, routines: const [testRoutine]);

        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        expect(
          find.text('Are you sure you want to delete "Morning Wakeup"?'),
          findsOneWidget,
        );

        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.widgetWithText(TextButton, 'Cancel'),
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(() => mockRoutineRepository.deleteRoutine(any()));
        expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
      },
    );

    testWidgets('Deletes routine when confirmation dialog is confirmed', (
      WidgetTester tester,
    ) async {
      when(() => mockRoutineRepository.deleteRoutine('1'))
          .thenAnswer((_) async {});

      await pumpHomeScreen(tester, routines: const [testRoutine]);

      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(TextButton, 'Delete'),
        ),
      );
      await tester.pumpAndSettle();

      verify(() => mockRoutineRepository.deleteRoutine('1')).called(1);
      expect(find.text('No routines yet. Tap + to add one.'), findsOneWidget);
    });

    testWidgets('Shows offline banner immediately when launched offline', (
      WidgetTester tester,
    ) async {
      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);

      await pumpHomeScreen(tester, routines: const [testRoutine]);

      expect(
        find.text('No internet connection — limited offline mode'),
        findsOneWidget,
      );
      expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
    });

    testWidgets(
      'Shows and hides offline banner in real time on connectivity changes',
      (WidgetTester tester) async {
        final controller = StreamController<bool>.broadcast();
        addTearDown(controller.close);
        when(() => mockConnectivityService.onConnectivityChanged)
            .thenAnswer((_) => controller.stream);

        await pumpHomeScreen(tester);
        expect(
          find.text('No internet connection — limited offline mode'),
          findsNothing,
        );

        controller.add(false);
        await tester.pumpAndSettle();
        expect(
          find.text('No internet connection — limited offline mode'),
          findsOneWidget,
        );

        controller.add(true);
        await tester.pumpAndSettle();
        expect(
          find.text('No internet connection — limited offline mode'),
          findsNothing,
        );
      },
    );

    testWidgets('Cancels connectivity subscription on dispose', (
      WidgetTester tester,
    ) async {
      final controller = StreamController<bool>();
      addTearDown(controller.close);
      when(() => mockConnectivityService.onConnectivityChanged)
          .thenAnswer((_) => controller.stream);

      await pumpHomeScreen(tester);
      expect(controller.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(controller.hasListener, isFalse);
    });
  });

  group('HomeScreen MQTT & Lifecycle Tests', () {
    testWidgets('Connects MQTT on startup when online and skips when offline', (
      WidgetTester tester,
    ) async {
      await pumpHomeScreen(tester);
      verify(() => mockMqttService.connect()).called(1);

      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);
      await pumpHomeScreen(tester);
      verifyNever(() => mockMqttService.connect());
    });

    testWidgets(
      'Updates SensorStatusCard in real time on MQTT status and reading events',
      (WidgetTester tester) async {
        final statusController = StreamController<MqttStatus>.broadcast();
        final readingController = StreamController<SensorReading>.broadcast();
        addTearDown(statusController.close);
        addTearDown(readingController.close);
        when(() => mockMqttService.status)
            .thenAnswer((_) => statusController.stream);
        when(() => mockMqttService.readings)
            .thenAnswer((_) => readingController.stream);

        await pumpHomeScreen(tester);
        await selectDrawerTab(tester, 'Monitoring');
        expect(find.text('Waiting for sensor data...'), findsOneWidget);

        statusController.add(MqttStatus.connected);
        readingController.add(
          SensorReading(
            topic: 'smartsynchub/sensor/temperature',
            payload: '26.4 °C',
            receivedAt: DateTime(2026, 12, 1, 14, 22, 5),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('26.4 °C'), findsOneWidget);
        expect(find.text('Last received: 14:22:05'), findsOneWidget);
      },
    );

    testWidgets(
      'Disconnects MQTT when offline and auto-reconnects when online',
      (WidgetTester tester) async {
        final connectivityController = StreamController<bool>.broadcast();
        addTearDown(connectivityController.close);
        when(() => mockConnectivityService.onConnectivityChanged)
            .thenAnswer((_) => connectivityController.stream);

        await pumpHomeScreen(tester);
        verify(() => mockMqttService.connect()).called(1);
        await selectDrawerTab(tester, 'Monitoring');

        connectivityController.add(false);
        await tester.pumpAndSettle();
        verify(() => mockMqttService.disconnect()).called(1);
        expect(find.text('Offline'), findsOneWidget);

        connectivityController.add(true);
        await tester.pumpAndSettle();
        verify(() => mockMqttService.connect()).called(1);
      },
    );

    testWidgets('Tapping Reconnect when online triggers mqttService.connect', (
      WidgetTester tester,
    ) async {
      await pumpHomeScreen(tester);
      verify(() => mockMqttService.connect()).called(1);
      await selectDrawerTab(tester, 'Monitoring');

      await tester.tap(find.text('Reconnect'));
      await tester.pumpAndSettle();

      verify(() => mockMqttService.connect()).called(1);
    });

    testWidgets(
      'Switches between Routines and Monitoring tabs via drawer menu',
      (WidgetTester tester) async {
        await pumpHomeScreen(tester, routines: const [testRoutine]);

        expect(find.text('My IoT Routines'), findsOneWidget);
        expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.text('Live Thermal Sensor'), findsNothing);

        await selectDrawerTab(tester, 'Monitoring');

        expect(find.text('Sensor Monitoring'), findsOneWidget);
        expect(find.text('Live Thermal Sensor'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text('07:00 AM - Morning Wakeup'), findsNothing);

        await selectDrawerTab(tester, 'Routines');

        expect(find.text('My IoT Routines'), findsOneWidget);
        expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.text('Live Thermal Sensor'), findsNothing);
      },
    );

    testWidgets('Keeps OfflineBanner visible on Monitoring tab when offline', (
      WidgetTester tester,
    ) async {
      when(() => mockConnectivityService.hasConnection())
          .thenAnswer((_) async => false);

      await pumpHomeScreen(tester);
      expect(
        find.text('No internet connection — limited offline mode'),
        findsOneWidget,
      );

      await selectDrawerTab(tester, 'Monitoring');

      expect(
        find.text('No internet connection — limited offline mode'),
        findsOneWidget,
      );
      expect(find.text('Offline'), findsOneWidget);
    });

    testWidgets('Cancels connectivity and MQTT subscriptions on dispose', (
      WidgetTester tester,
    ) async {
      final connectivityController = StreamController<bool>();
      final statusController = StreamController<MqttStatus>();
      final readingController = StreamController<SensorReading>();
      addTearDown(connectivityController.close);
      addTearDown(statusController.close);
      addTearDown(readingController.close);
      when(() => mockConnectivityService.onConnectivityChanged)
          .thenAnswer((_) => connectivityController.stream);
      when(() => mockMqttService.status)
          .thenAnswer((_) => statusController.stream);
      when(() => mockMqttService.readings)
          .thenAnswer((_) => readingController.stream);

      await pumpHomeScreen(tester);
      expect(connectivityController.hasListener, isTrue);
      expect(statusController.hasListener, isTrue);
      expect(readingController.hasListener, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      expect(connectivityController.hasListener, isFalse);
      expect(statusController.hasListener, isFalse);
      expect(readingController.hasListener, isFalse);
    });

    testWidgets('Shows loading indicator while routines future is pending', (
      WidgetTester tester,
    ) async {
      final completer = Completer<List<Routine>>();
      when(() => mockRoutineRepository.getAllRoutines())
          .thenAnswer((_) => completer.future);

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            routineRepository: mockRoutineRepository,
            connectivityService: mockConnectivityService,
            mqttService: mockMqttService,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(const [testRoutine]);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
    });

    testWidgets('Shows error view on load failure and retries successfully', (
      WidgetTester tester,
    ) async {
      var attempts = 0;
      when(() => mockRoutineRepository.getAllRoutines()).thenAnswer((_) async {
        attempts++;
        if (attempts == 1) {
          throw const ApiException('Server error (500).');
        }
        return const [testRoutine];
      });

      await tester.pumpWidget(
        MaterialApp(
          home: HomeScreen(
            routineRepository: mockRoutineRepository,
            connectivityService: mockConnectivityService,
            mqttService: mockMqttService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Server error (500).'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(find.text('07:00 AM - Morning Wakeup'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('Shows SnackBar when toggling routine fails', (
      WidgetTester tester,
    ) async {
      when(
        () => mockRoutineRepository.updateRoutine(any()),
      ).thenThrow(const ApiException('Cannot update routines while offline.'));

      await pumpHomeScreen(tester, routines: const [testRoutine]);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(
        find.text('Cannot update routines while offline.'),
        findsOneWidget,
      );
      final switchWidget = tester.widget<Switch>(find.byType(Switch));
      expect(switchWidget.value, isTrue);
    });
  });
}
