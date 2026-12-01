import 'package:flutter_app/domain/models/sensor_reading.dart';

abstract class IMqttService {
  String get broker;
  String get topic;
  MqttStatus get currentStatus;
  SensorReading? get latestReading;
  Stream<SensorReading> get readings;
  Stream<MqttStatus> get status;

  Future<void> connect();
  void disconnect();
  void dispose();
}
