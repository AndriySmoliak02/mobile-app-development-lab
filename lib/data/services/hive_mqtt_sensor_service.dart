import 'dart:async';
import 'dart:math';

import 'package:lab_04/domain/services/mqtt_sensor_service.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class HiveMqttSensorService implements MqttSensorService {
  HiveMqttSensorService({this.topic = defaultTopic});

  static const String brokerHost = 'broker.hivemq.com';
  static const int brokerPort = 1883;
  static const String defaultTopic = 'andriy-smoliak/lab-04/sensor/temperature';

  final String topic;
  final StreamController<SensorConnectionStatus> _statusController =
      StreamController<SensorConnectionStatus>.broadcast();
  final StreamController<SensorReading> _readingController =
      StreamController<SensorReading>.broadcast();

  MqttServerClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>?
  _updatesSubscription;
  Future<void>? _connectFuture;

  @override
  Stream<SensorConnectionStatus> get connectionStatuses =>
      _statusController.stream;

  @override
  Stream<SensorReading> get readings => _readingController.stream;

  @override
  Future<void> connect() {
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) {
      return Future<void>.value();
    }
    final Future<void>? pendingConnection = _connectFuture;
    if (pendingConnection != null) {
      return pendingConnection;
    }

    final Future<void> connection = _connectAndListen();
    _connectFuture = connection;
    return connection.whenComplete(() {
      if (identical(_connectFuture, connection)) {
        _connectFuture = null;
      }
    });
  }

  Future<void> _connectAndListen() async {
    final String clientId =
        'lab04_${DateTime.now().microsecondsSinceEpoch}_'
        '${Random.secure().nextInt(0x7fffffff)}';
    final MqttServerClient client = MqttServerClient.withPort(
      brokerHost,
      clientId,
      brokerPort,
    );
    client.logging(on: false);
    client
      ..keepAlivePeriod = 20
      ..connectionTimeout = 10000
      ..onConnected = () {
        _emitStatus(
          const SensorConnectionStatus(SensorConnectionState.connected),
        );
      }
      ..onDisconnected = () {
        _emitStatus(
          const SensorConnectionStatus(SensorConnectionState.disconnected),
        );
      }
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
          .withWillQos(MqttQos.atMostOnce);
    _client = client;
    _emitStatus(const SensorConnectionStatus(SensorConnectionState.connecting));

    try {
      final MqttClientConnectionStatus? status = await client.connect();
      if (!identical(_client, client)) {
        client.disconnect();
        return;
      }
      if (status?.state != MqttConnectionState.connected) {
        throw const MqttSensorException('Брокер MQTT не прийняв підключення.');
      }

      client.subscribe(topic, MqttQos.atMostOnce);
      final Stream<List<MqttReceivedMessage<MqttMessage>>>? updates =
          client.updates;
      if (updates == null) {
        throw const MqttSensorException(
          'Не вдалося створити потік повідомлень MQTT.',
        );
      }
      _updatesSubscription = updates.listen(
        _handleMessages,
        onError: (Object error, StackTrace stackTrace) {
          _emitStatus(
            SensorConnectionStatus(
              SensorConnectionState.error,
              message: 'Помилка потоку MQTT: $error',
            ),
          );
        },
      );
      _emitStatus(
        const SensorConnectionStatus(SensorConnectionState.connected),
      );
    } on Exception catch (error) {
      client.disconnect();
      if (identical(_client, client)) {
        _client = null;
      }
      final MqttSensorException failure = error is MqttSensorException
          ? error
          : MqttSensorException('Не вдалося підключитися до MQTT: $error');
      _emitStatus(
        SensorConnectionStatus(
          SensorConnectionState.error,
          message: failure.message,
        ),
      );
      throw failure;
    }
  }

  void _handleMessages(List<MqttReceivedMessage<MqttMessage>> messages) {
    for (final MqttReceivedMessage<MqttMessage> message in messages) {
      if (message.topic != topic) {
        continue;
      }
      if (message.payload is! MqttPublishMessage) {
        _emitStatus(
          const SensorConnectionStatus(
            SensorConnectionState.error,
            message: 'Отримано повідомлення MQTT невідомого формату.',
          ),
        );
        continue;
      }
      final MqttPublishMessage publishMessage =
          message.payload as MqttPublishMessage;
      final String payload = MqttPublishPayload.bytesToStringAsString(
        publishMessage.payload.message,
      ).trim();
      if (payload.isEmpty) {
        _emitStatus(
          const SensorConnectionStatus(
            SensorConnectionState.error,
            message: 'Отримано порожнє показання MQTT.',
          ),
        );
        continue;
      }
      if (!_readingController.isClosed) {
        _readingController.add(
          SensorReading(payload: payload, receivedAt: DateTime.now()),
        );
      }
    }
  }

  @override
  Future<void> disconnect() async {
    final StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>?
    subscription = _updatesSubscription;
    _updatesSubscription = null;
    await subscription?.cancel();

    final MqttServerClient? client = _client;
    _client = null;
    client?.disconnect();
    _emitStatus(
      const SensorConnectionStatus(SensorConnectionState.disconnected),
    );
  }

  void _emitStatus(SensorConnectionStatus status) {
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }
}
