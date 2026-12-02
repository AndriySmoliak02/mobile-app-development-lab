import 'dart:async';

import 'package:lab_04/app_routes.dart';
import 'package:lab_04/data/smart_device.dart';
import 'package:lab_04/domain/models/user_account.dart';
import 'package:lab_04/domain/repositories/auth_repository.dart';
import 'package:lab_04/domain/repositories/device_repository.dart';
import 'package:lab_04/domain/services/mqtt_sensor_service.dart';
import 'package:lab_04/domain/services/network_status_service.dart';
import 'package:lab_04/widgets/device_card.dart';
import 'package:lab_04/widgets/device_form_dialog.dart';
import 'package:material_ui/material_ui.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.user,
    required this.authRepository,
    required this.deviceRepository,
    required this.networkStatusService,
    required this.mqttSensorService,
    super.key,
  });

  final UserAccount user;
  final AuthRepository authRepository;
  final DeviceRepository deviceRepository;
  final NetworkStatusService networkStatusService;
  final MqttSensorService mqttSensorService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<SmartDevice> _devices = <SmartDevice>[];
  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  bool? _hasInternetAccess;
  String? _networkError;
  SensorConnectionStatus _sensorStatus = const SensorConnectionStatus(
    SensorConnectionState.disconnected,
  );
  SensorReading? _latestReading;
  StreamSubscription<bool>? _networkSubscription;
  StreamSubscription<SensorConnectionStatus>? _sensorStatusSubscription;
  StreamSubscription<SensorReading>? _sensorReadingSubscription;

  @override
  void initState() {
    super.initState();
    _loadDevices();
    _networkSubscription = widget.networkStatusService.statusChanges.listen(
      _handleNetworkStatus,
      onError: (Object error, StackTrace stackTrace) {
        _handleNetworkError(error);
      },
    );
    _sensorStatusSubscription = widget.mqttSensorService.connectionStatuses
        .listen(
          _handleSensorStatus,
          onError: (Object error, StackTrace stackTrace) {
            _handleSensorStreamError(error);
          },
        );
    _sensorReadingSubscription = widget.mqttSensorService.readings.listen(
      _handleSensorReading,
      onError: (Object error, StackTrace stackTrace) {
        _handleSensorStreamError(error);
      },
    );
    unawaited(_refreshNetworkStatus());
  }

  Future<void> _refreshNetworkStatus() async {
    try {
      _handleNetworkStatus(
        await widget.networkStatusService.hasInternetAccess(),
      );
    } on NetworkStatusException catch (error) {
      _handleNetworkError(error);
    }
  }

  void _handleNetworkStatus(bool hasInternetAccess) {
    if (!mounted || _hasInternetAccess == hasInternetAccess) {
      return;
    }
    setState(() {
      _hasInternetAccess = hasInternetAccess;
      _networkError = null;
    });
    if (hasInternetAccess) {
      unawaited(_connectSensor());
    } else {
      unawaited(_disconnectSensor());
    }
  }

  void _handleNetworkError(Object error) {
    if (!mounted) {
      return;
    }
    final bool shouldDisconnect = _hasInternetAccess != false;
    setState(() {
      _hasInternetAccess = false;
      _networkError = error.toString();
    });
    if (shouldDisconnect) {
      unawaited(_disconnectSensor());
    }
  }

  Future<void> _connectSensor() async {
    try {
      await widget.mqttSensorService.connect();
    } on MqttSensorException catch (error) {
      if (mounted) {
        setState(
          () => _sensorStatus = SensorConnectionStatus(
            SensorConnectionState.error,
            message: error.message,
          ),
        );
      }
    }
  }

  Future<void> _disconnectSensor() async {
    try {
      await widget.mqttSensorService.disconnect();
    } on MqttSensorException catch (error) {
      if (mounted) {
        setState(
          () => _sensorStatus = SensorConnectionStatus(
            SensorConnectionState.error,
            message: error.message,
          ),
        );
      }
    }
  }

  void _handleSensorStatus(SensorConnectionStatus status) {
    if (mounted) {
      setState(() => _sensorStatus = status);
    }
  }

  void _handleSensorReading(SensorReading reading) {
    if (mounted) {
      setState(() => _latestReading = reading);
    }
  }

  void _handleSensorStreamError(Object error) {
    if (mounted) {
      setState(
        () => _sensorStatus = SensorConnectionStatus(
          SensorConnectionState.error,
          message: 'Помилка потоку MQTT: $error',
        ),
      );
    }
  }

  Future<void> _loadDevices() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final List<SmartDevice> devices = await widget.deviceRepository.getAll(
        widget.user.email,
      );
      if (mounted) {
        setState(() {
          _devices = devices;
          _isLoading = false;
        });
      }
    } on DeviceRepositoryException catch (error) {
      if (mounted) {
        setState(() {
          _errorMessage = error.message;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _editDevice({SmartDevice? device}) async {
    final SmartDevice? edited = await showDialog<SmartDevice>(
      context: context,
      builder: (BuildContext context) => DeviceFormDialog(device: device),
    );
    if (edited == null) {
      return;
    }
    if (!mounted) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (device == null) {
        final SmartDevice created = await widget.deviceRepository.create(
          widget.user.email,
          edited,
        );
        if (mounted) {
          setState(() => _devices = <SmartDevice>[..._devices, created]);
        }
      } else {
        await widget.deviceRepository.update(widget.user.email, edited);
        if (mounted) {
          setState(() {
            _devices = _devices
                .map((SmartDevice item) => item.id == edited.id ? edited : item)
                .toList();
          });
        }
      }
    } on DeviceRepositoryException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _addDevice() => _editDevice();

  Future<void> _deleteDevice(SmartDevice device) async {
    final bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (BuildContext context) => AlertDialog(
            title: const Text('Видалити пристрій?'),
            content: Text('Пристрій «${device.name}» буде видалено.'),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Скасувати'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Видалити'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed) {
      return;
    }
    if (!mounted) {
      return;
    }

    setState(() => _isSaving = true);
    try {
      await widget.deviceRepository.delete(widget.user.email, device.id);
      if (mounted) {
        setState(
          () => _devices = _devices
              .where((SmartDevice item) => item.id != device.id)
              .toList(),
        );
      }
    } on DeviceRepositoryException catch (error) {
      _showError(error.message);
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    unawaited(_networkSubscription?.cancel());
    unawaited(_sensorStatusSubscription?.cancel());
    unawaited(_sensorReadingSubscription?.cancel());
    unawaited(widget.mqttSensorService.disconnect());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Мій розумний дім'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Профіль',
            onPressed: () => Navigator.pushNamed<void>(
              context,
              AppRoutes.profile,
              arguments: widget.user,
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          _buildNetworkBanner(),
          if (_isSaving) const LinearProgressIndicator(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading || _isSaving ? null : _addDevice,
        icon: const Icon(Icons.add),
        label: const Text('Додати пристрій'),
      ),
    );
  }

  Widget _buildNetworkBanner() {
    final String? message =
        _networkError ??
        (_hasInternetAccess == false
            ? 'Немає інтернет-з’єднання. MQTT-дані тимчасово недоступні.'
            : _hasInternetAccess == null
            ? 'Перевіряємо інтернет-з’єднання…'
            : null);
    if (message == null) {
      return const SizedBox.shrink();
    }

    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool hasError = _hasInternetAccess == false || _networkError != null;
    return Container(
      width: double.infinity,
      color: hasError ? colors.errorContainer : colors.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: <Widget>[
          Icon(
            hasError ? Icons.wifi_off : Icons.wifi_find,
            color: hasError ? colors.onErrorContainer : colors.onSurface,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: hasError ? colors.onErrorContainer : colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadDevices,
                child: const Text('Спробувати ще раз'),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final int columns = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 560
            ? 2
            : 1;
        final double width = constraints.maxWidth > 1100
            ? 1100
            : constraints.maxWidth;

        return Center(
          child: SizedBox(
            width: width,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Доброго дня, ${widget.user.name}!',
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  const Text('Керуйте пристроями вашого розумного дому.'),
                  const SizedBox(height: 22),
                  _OverviewCard(deviceCount: _devices.length),
                  const SizedBox(height: 14),
                  _SensorCard(status: _sensorStatus, reading: _latestReading),
                  const SizedBox(height: 28),
                  Text(
                    'Пристрої',
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 12),
                  if (_devices.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Пристроїв ще немає. Додайте перший.'),
                      ),
                    )
                  else
                    GridView.builder(
                      itemCount: _devices.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 240,
                      ),
                      itemBuilder: (BuildContext context, int index) {
                        final SmartDevice device = _devices[index];
                        return DeviceCard(
                          device: device,
                          onTap: () => Navigator.pushNamed<void>(
                            context,
                            AppRoutes.deviceDetails,
                            arguments: device,
                          ),
                          onEdit: () => _editDevice(device: device),
                          onDelete: () => _deleteDevice(device),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({required this.deviceCount});

  final int deviceCount;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 28,
          runSpacing: 18,
          children: <Widget>[
            _OverviewValue(label: 'Пристрої', value: deviceCount.toString()),
            const _OverviewValue(label: 'Безпека', value: 'У нормі'),
          ],
        ),
      ),
    );
  }
}

class _SensorCard extends StatelessWidget {
  const _SensorCard({required this.status, required this.reading});

  final SensorConnectionStatus status;
  final SensorReading? reading;

  @override
  Widget build(BuildContext context) {
    final String connectionLabel = switch (status.state) {
      SensorConnectionState.disconnected => 'Від’єднано від брокера',
      SensorConnectionState.connecting => 'Підключення до MQTT…',
      SensorConnectionState.connected => 'Підключено до брокера HiveMQ',
      SensorConnectionState.error => status.message ?? 'Помилка MQTT',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: <Widget>[
            const Icon(Icons.thermostat, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Температура з MQTT',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(reading?.payload ?? 'Очікуємо показання…'),
                  const SizedBox(height: 4),
                  Text(
                    connectionLabel,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OverviewValue extends StatelessWidget {
  const _OverviewValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 130,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}
