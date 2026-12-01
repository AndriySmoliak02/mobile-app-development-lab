import 'dart:async';
import 'dart:math';

import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService implements IMqttService {
  static const String defaultBroker = 'broker.hivemq.com';
  static const int defaultPort = 1883;
  static const String defaultTopic = 'smartsynchub/sensor/temperature';
  static const int _keepAliveSeconds = 20;
  static const int _connectTimeoutMs = 5000;

  final MqttServerClient _client;
  final String _broker;
  @override
  final String topic;
  final DateTime Function() _now;
  final StreamController<SensorReading> _readingsController =
      StreamController<SensorReading>.broadcast();
  final StreamController<MqttStatus> _statusController =
      StreamController<MqttStatus>.broadcast();

  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>?
  _updatesSubscription;
  MqttStatus _currentStatus = MqttStatus.disconnected;
  SensorReading? _latestReading;
  int _connectionAttemptId = 0;
  bool _isDisposed = false;

  MqttService({
    MqttServerClient? client,
    String broker = defaultBroker,
    int port = defaultPort,
    this.topic = defaultTopic,
    String? clientId,
    DateTime Function()? now,
  }) : _broker = broker,
       _now = now ?? DateTime.now,
       _client =
           client ??
           _createDefaultClient(
             broker: broker,
             port: port,
             clientId: clientId ?? _generateClientId(),
           ) {
    _client.onDisconnected = _handleDisconnected;
  }

  static MqttServerClient _createDefaultClient({
    required String broker,
    required int port,
    required String clientId,
  }) {
    final client = MqttServerClient.withPort(broker, clientId, port)
      ..logging(on: false)
      ..keepAlivePeriod = _keepAliveSeconds
      ..connectTimeoutPeriod = _connectTimeoutMs
      ..connectionMessage = MqttConnectMessage()
          .withClientIdentifier(clientId)
          .startClean()
          .withWillQos(MqttQos.atMostOnce);
    return client;
  }

  static String _generateClientId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = Random().nextInt(100000);
    return 'smartsynchub_${timestamp}_$suffix';
  }

  @override
  String get broker => _broker;

  @override
  MqttStatus get currentStatus => _currentStatus;

  @override
  SensorReading? get latestReading => _latestReading;

  @override
  Stream<SensorReading> get readings => _readingsController.stream;

  @override
  Stream<MqttStatus> get status => _statusController.stream;

  @override
  Future<void> connect() async {
    if (_isDisposed ||
        _currentStatus == MqttStatus.connecting ||
        _currentStatus == MqttStatus.connected) {
      return;
    }

    final attemptId = ++_connectionAttemptId;
    _setStatus(MqttStatus.connecting);
    _updatesSubscription?.cancel();
    _updatesSubscription = null;

    try {
      await _client.connect();
    } catch (_) {
      if (!_isDisposed && attemptId == _connectionAttemptId) {
        _setStatus(MqttStatus.error);
        _safeDisconnectClient();
      }
      return;
    }

    if (_isDisposed || attemptId != _connectionAttemptId) {
      _safeDisconnectClient();
      return;
    }

    if (_client.connectionStatus?.state == MqttConnectionState.connected) {
      _client.subscribe(topic, MqttQos.atMostOnce);
      _updatesSubscription = _client.updates?.listen(_handleUpdates);
      _setStatus(MqttStatus.connected);
    } else {
      _setStatus(MqttStatus.error);
      _safeDisconnectClient();
    }
  }

  void _handleUpdates(List<MqttReceivedMessage<MqttMessage>> messages) {
    if (_isDisposed) return;

    for (final received in messages) {
      final message = received.payload;
      if (message is! MqttPublishMessage) continue;

      final payload = MqttPublishPayload.bytesToStringAsString(
        message.payload.message,
      );
      final reading = SensorReading(
        topic: received.topic,
        payload: payload,
        receivedAt: _now(),
      );
      _latestReading = reading;
      if (!_readingsController.isClosed) {
        _readingsController.add(reading);
      }
    }
  }

  void _handleDisconnected() {
    if (_isDisposed) return;

    _updatesSubscription?.cancel();
    _updatesSubscription = null;
    if (_currentStatus != MqttStatus.error &&
        _currentStatus != MqttStatus.disconnected) {
      _setStatus(MqttStatus.disconnected);
    }
  }

  void _setStatus(MqttStatus status) {
    if (_isDisposed) return;
    _currentStatus = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }

  void _safeDisconnectClient() {
    try {
      _client.disconnect();
    } catch (_) {
      // Ignore client disconnect errors during cleanup or failed connects.
    }
  }

  @override
  void disconnect() {
    if (_isDisposed) return;

    _connectionAttemptId++;
    _updatesSubscription?.cancel();
    _updatesSubscription = null;
    _setStatus(MqttStatus.disconnected);
    _safeDisconnectClient();
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _connectionAttemptId++;
    _updatesSubscription?.cancel();
    _updatesSubscription = null;
    _safeDisconnectClient();
    if (!_readingsController.isClosed) {
      _readingsController.close();
    }
    if (!_statusController.isClosed) {
      _statusController.close();
    }
  }
}
