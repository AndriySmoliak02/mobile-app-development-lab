enum SensorConnectionState { disconnected, connecting, connected, error }

class SensorConnectionStatus {
  const SensorConnectionStatus(this.state, {this.message});

  final SensorConnectionState state;
  final String? message;
}

class SensorReading {
  const SensorReading({required this.payload, required this.receivedAt});

  final String payload;
  final DateTime receivedAt;
}

abstract interface class MqttSensorService {
  Stream<SensorConnectionStatus> get connectionStatuses;

  Stream<SensorReading> get readings;

  Future<void> connect();

  Future<void> disconnect();
}

class MqttSensorException implements Exception {
  const MqttSensorException(this.message);

  final String message;

  @override
  String toString() => message;
}
