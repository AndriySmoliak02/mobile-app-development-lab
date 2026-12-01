import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/domain/services/i_connectivity_service.dart';
import 'package:flutter_app/domain/services/i_mqtt_service.dart';

class HomeStatusController extends ChangeNotifier {
  final IConnectivityService connectivityService;
  final IMqttService _mqttService;

  bool _isOffline = false;
  MqttStatus _mqttStatus;
  SensorReading? _latestReading;
  StreamSubscription<bool>? _connectivitySubscription;
  StreamSubscription<MqttStatus>? _mqttStatusSubscription;
  StreamSubscription<SensorReading>? _mqttReadingSubscription;
  bool _isDisposed = false;

  HomeStatusController({
    required this.connectivityService,
    required IMqttService mqttService,
  }) : _mqttService = mqttService,
       _mqttStatus = mqttService.currentStatus,
       _latestReading = mqttService.latestReading;

  bool get isOffline => _isOffline;
  MqttStatus get mqttStatus => _mqttStatus;
  SensorReading? get latestReading => _latestReading;

  void init() {
    _mqttStatusSubscription = _mqttService.status.listen((status) {
      if (_isDisposed) return;
      _mqttStatus = status;
      notifyListeners();
    });
    _mqttReadingSubscription = _mqttService.readings.listen((reading) {
      if (_isDisposed) return;
      _latestReading = reading;
      notifyListeners();
    });
    _connectivitySubscription = connectivityService.onConnectivityChanged
        .listen((isOnline) {
          if (_isDisposed) return;
          _isOffline = !isOnline;
          notifyListeners();
          if (isOnline) {
            unawaited(_mqttService.connect());
          } else {
            _mqttService.disconnect();
          }
        });
    unawaited(_checkInitialConnectivity());
  }

  Future<void> _checkInitialConnectivity() async {
    final isOnline = await connectivityService.hasConnection();
    if (_isDisposed) return;
    _isOffline = !isOnline;
    notifyListeners();
    if (isOnline) {
      unawaited(_mqttService.connect());
    }
  }

  void reconnect() {
    if (_isOffline ||
        _mqttStatus == MqttStatus.connecting ||
        _mqttStatus == MqttStatus.connected) {
      return;
    }
    unawaited(_mqttService.connect());
  }

  @override
  void dispose() {
    _isDisposed = true;
    _connectivitySubscription?.cancel();
    _mqttStatusSubscription?.cancel();
    _mqttReadingSubscription?.cancel();
    super.dispose();
  }
}
