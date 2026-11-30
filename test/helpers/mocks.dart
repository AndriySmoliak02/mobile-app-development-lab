import 'package:flutter_app/domain/models/routine.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/models/user.dart';
import 'package:flutter_app/domain/repositories/i_routine_repository.dart';
import 'package:flutter_app/domain/repositories/i_user_repository.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements IUserRepository {}

class MockRoutineRepository extends Mock implements IRoutineRepository {}

class MockConnectivityService extends Mock implements IConnectivityService {}

class MockMqttService extends Mock implements IMqttService {}

void stubMockMqttService(MockMqttService mockMqttService) {
  when(() => mockMqttService.broker).thenReturn('broker.hivemq.com');
  when(() => mockMqttService.topic)
      .thenReturn('smartsynchub/sensor/temperature');
  when(() => mockMqttService.currentStatus).thenReturn(MqttStatus.disconnected);
  when(() => mockMqttService.latestReading).thenReturn(null);
  when(() => mockMqttService.status)
      .thenAnswer((_) => const Stream<MqttStatus>.empty());
  when(() => mockMqttService.readings)
      .thenAnswer((_) => const Stream<SensorReading>.empty());
  when(() => mockMqttService.connect()).thenAnswer((_) async {});
}

class FakeRoutine extends Fake implements Routine {}

const testUser = User(
  name: 'Jane Doe',
  email: 'jane@example.com',
  password: 'password123',
);

const testRoutine = Routine(
  id: '1',
  time: '07:00 AM',
  title: 'Morning Wakeup',
  subtitle: 'Lights ON, Coffee Maker ON',
  icon: 'wb_sunny',
);
