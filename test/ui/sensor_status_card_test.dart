import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/ui/widgets/sensor_status_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('SensorStatusCard Widget Tests', () {
    testWidgets(
      'Renders provided title, icon, waiting message, and placeholder',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SensorStatusCard(
                title: 'Humidity Sensor',
                icon: Icons.water_drop,
                status: MqttStatus.disconnected,
                latestReading: null,
                isOffline: false,
                onReconnect: () {},
              ),
            ),
          ),
        );

        expect(find.text('Humidity Sensor'), findsOneWidget);
        expect(find.byIcon(Icons.water_drop), findsOneWidget);
        expect(find.text('Disconnected'), findsOneWidget);
        expect(find.text('Waiting for sensor data...'), findsOneWidget);
        expect(find.text('--'), findsOneWidget);
        expect(find.textContaining('hivemq'), findsNothing);
        expect(find.textContaining('Topic:'), findsNothing);
      },
    );

    testWidgets(
      'Displays Connected status, reading, timestamp, and hides Reconnect',
      (WidgetTester tester) async {
        final reading = SensorReading(
          topic: 'smartsynchub/sensor/temperature',
          payload: '23.5 °C',
          receivedAt: DateTime(2026, 12, 1, 9, 5, 7),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SensorStatusCard(
                title: 'Live Thermal Sensor',
                icon: Icons.thermostat,
                status: MqttStatus.connected,
                latestReading: reading,
                isOffline: false,
                onReconnect: () {},
              ),
            ),
          ),
        );

        expect(find.text('Live Thermal Sensor'), findsOneWidget);
        expect(find.byIcon(Icons.thermostat), findsOneWidget);
        expect(find.text('Connected'), findsOneWidget);
        expect(find.text('23.5 °C'), findsOneWidget);
        expect(find.text('Last received: 09:05:07'), findsOneWidget);
        expect(find.text('Reconnect'), findsNothing);
      },
    );

    testWidgets('Disables Reconnect button when offline or connecting', (
      WidgetTester tester,
    ) async {
      var reconnectCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SensorStatusCard(
              title: 'Live Thermal Sensor',
              icon: Icons.thermostat,
              status: MqttStatus.connected,
              latestReading: null,
              isOffline: true,
              onReconnect: () => reconnectCount++,
            ),
          ),
        ),
      );

      expect(find.text('Offline'), findsOneWidget);
      await tester.tap(find.text('Reconnect'));
      expect(reconnectCount, 0);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SensorStatusCard(
              title: 'Live Thermal Sensor',
              icon: Icons.thermostat,
              status: MqttStatus.connecting,
              latestReading: null,
              isOffline: false,
              onReconnect: () => reconnectCount++,
            ),
          ),
        ),
      );

      expect(find.text('Connecting...'), findsOneWidget);
      await tester.tap(find.text('Reconnect'));
      expect(reconnectCount, 0);
    });

    testWidgets('Shows Connection Error and invokes onReconnect when tapped', (
      WidgetTester tester,
    ) async {
      var reconnectCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SensorStatusCard(
              title: 'Live Thermal Sensor',
              icon: Icons.thermostat,
              status: MqttStatus.error,
              latestReading: null,
              isOffline: false,
              onReconnect: () => reconnectCount++,
            ),
          ),
        ),
      );

      expect(find.text('Connection Error'), findsOneWidget);
      await tester.tap(find.text('Reconnect'));
      expect(reconnectCount, 1);
    });
  });
}
