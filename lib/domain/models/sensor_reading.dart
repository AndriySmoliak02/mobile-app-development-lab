enum MqttStatus { disconnected, connecting, connected, error }

class SensorReading {
  final String topic;
  final String payload;
  final DateTime receivedAt;

  const SensorReading({
    required this.topic,
    required this.payload,
    required this.receivedAt,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SensorReading &&
        other.topic == topic &&
        other.payload == payload &&
        other.receivedAt == receivedAt;
  }

  @override
  int get hashCode => Object.hash(topic, payload, receivedAt);

  @override
  String toString() {
    return 'SensorReading('
        'topic: $topic, payload: $payload, receivedAt: $receivedAt'
        ')';
  }
}
