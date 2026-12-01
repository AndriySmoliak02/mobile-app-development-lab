import 'dart:async';

import 'package:flutter_app/data/services/mqtt_service.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MockMqttServerClient extends Mock implements MqttServerClient {}

MqttReceivedMessage<MqttMessage> buildPublishMessage(
  String topic,
  String text,
) {
  final builder = MqttClientPayloadBuilder()..addUTF8String(text);
  final publishMessage = MqttPublishMessage()
    ..toTopic(topic)
    ..publishData(builder.payload!);
  return MqttReceivedMessage<MqttMessage>(topic, publishMessage);
}

void main() {
  late MockMqttServerClient mockClient;
  late StreamController<List<MqttReceivedMessage<MqttMessage>>> updatesCtrl;
  late MqttService service;
  final fixedTime = DateTime(2026, 12, 1, 9, 5, 7);

  setUpAll(() {
    registerFallbackValue(MqttQos.atMostOnce);
  });

  setUp(() {
    mockClient = MockMqttServerClient();
    updatesCtrl =
        StreamController<List<MqttReceivedMessage<MqttMessage>>>.broadcast();
    when(() => mockClient.updates).thenAnswer((_) => updatesCtrl.stream);
    when(() => mockClient.subscribe(any(), any())).thenReturn(null);
    when(() => mockClient.disconnect()).thenReturn(null);

    service = MqttService(client: mockClient, now: () => fixedTime);
  });

  tearDown(() async {
    service.dispose();
    await updatesCtrl.close();
  });

  group('MqttService - connect & updates', () {
    test('connects, subscribes, and emits connecting then connected', () async {
      final status = MqttClientConnectionStatus()
        ..state = MqttConnectionState.connected;
      when(() => mockClient.connectionStatus).thenReturn(status);
      when(() => mockClient.connect()).thenAnswer((_) async => status);

      final statuses = <MqttStatus>[];
      final sub = service.status.listen(statuses.add);

      await service.connect();
      await Future<void>.delayed(Duration.zero);

      expect(statuses, [MqttStatus.connecting, MqttStatus.connected]);
      expect(service.currentStatus, MqttStatus.connected);
      verify(
        () => mockClient.subscribe(
          'smartsynchub/sensor/temperature',
          MqttQos.atMostOnce,
        ),
      ).called(1);
      await sub.cancel();
    });

    test(
      'decodes UTF-8 payload into SensorReading and updates latest',
      () async {
        final status = MqttClientConnectionStatus()
          ..state = MqttConnectionState.connected;
        when(() => mockClient.connectionStatus).thenReturn(status);
        when(() => mockClient.connect()).thenAnswer((_) async => status);

        final readings = <SensorReading>[];
        final sub = service.readings.listen(readings.add);

        await service.connect();
        updatesCtrl.add([
          buildPublishMessage('smartsynchub/sensor/temperature', '24.5 °C'),
        ]);
        await Future<void>.delayed(Duration.zero);

        final expected = SensorReading(
          topic: 'smartsynchub/sensor/temperature',
          payload: '24.5 °C',
          receivedAt: fixedTime,
        );
        expect(readings, [expected]);
        expect(service.latestReading, expected);
        await sub.cancel();
      },
    );

    test('emits error and disconnects when connect throws', () async {
      when(() => mockClient.connect()).thenThrow(Exception('socket error'));

      final statuses = <MqttStatus>[];
      final sub = service.status.listen(statuses.add);

      await service.connect();
      await Future<void>.delayed(Duration.zero);

      expect(statuses, [MqttStatus.connecting, MqttStatus.error]);
      expect(service.currentStatus, MqttStatus.error);
      verify(() => mockClient.disconnect()).called(1);
      await sub.cancel();
    });

    test('emits error when broker returns non-connected status', () async {
      final status = MqttClientConnectionStatus()
        ..state = MqttConnectionState.faulted;
      when(() => mockClient.connectionStatus).thenReturn(status);
      when(() => mockClient.connect()).thenAnswer((_) async => status);

      final statuses = <MqttStatus>[];
      final sub = service.status.listen(statuses.add);

      await service.connect();
      await Future<void>.delayed(Duration.zero);

      expect(statuses, [MqttStatus.connecting, MqttStatus.error]);
      expect(service.currentStatus, MqttStatus.error);
      verify(() => mockClient.disconnect()).called(1);
      await sub.cancel();
    });
  });

  group('MqttService - disconnect & lifecycle', () {
    test(
      'handles unsolicited disconnect callback and cancels updates',
      () async {
        final status = MqttClientConnectionStatus()
          ..state = MqttConnectionState.connected;
        when(() => mockClient.connectionStatus).thenReturn(status);
        when(() => mockClient.connect()).thenAnswer((_) async => status);

        final captured = verify(() => mockClient.onDisconnected = captureAny())
            .captured;
        final onDisconnected = captured.single as DisconnectCallback;

        final statuses = <MqttStatus>[];
        final sub = service.status.listen(statuses.add);

        await service.connect();
        expect(updatesCtrl.hasListener, isTrue);

        onDisconnected();
        await Future<void>.delayed(Duration.zero);

        expect(updatesCtrl.hasListener, isFalse);
        expect(statuses, [
          MqttStatus.connecting,
          MqttStatus.connected,
          MqttStatus.disconnected,
        ]);
        expect(service.currentStatus, MqttStatus.disconnected);
        verifyNever(() => mockClient.disconnect());
        await sub.cancel();
      },
    );

    test(
      'explicit disconnect cancels updates and disconnects client',
      () async {
        final status = MqttClientConnectionStatus()
          ..state = MqttConnectionState.connected;
        when(() => mockClient.connectionStatus).thenReturn(status);
        when(() => mockClient.connect()).thenAnswer((_) async => status);

        final statuses = <MqttStatus>[];
        final sub = service.status.listen(statuses.add);

        await service.connect();
        expect(updatesCtrl.hasListener, isTrue);

        service.disconnect();
        await Future<void>.delayed(Duration.zero);

        expect(updatesCtrl.hasListener, isFalse);
        expect(service.currentStatus, MqttStatus.disconnected);
        expect(statuses, [
          MqttStatus.connecting,
          MqttStatus.connected,
          MqttStatus.disconnected,
        ]);
        verify(() => mockClient.disconnect()).called(1);
        await sub.cancel();
      },
    );

    test('dispose cancels updates subscription and closes streams', () async {
      final status = MqttClientConnectionStatus()
        ..state = MqttConnectionState.connected;
      when(() => mockClient.connectionStatus).thenReturn(status);
      when(() => mockClient.connect()).thenAnswer((_) async => status);

      await service.connect();
      expect(updatesCtrl.hasListener, isTrue);

      final statusDone = expectLater(service.status, emitsDone);
      final readingsDone = expectLater(service.readings, emitsDone);

      service.dispose();

      expect(updatesCtrl.hasListener, isFalse);
      verify(() => mockClient.disconnect()).called(1);
      await statusDone;
      await readingsDone;
    });
  });
}
