import 'package:lab_2_1/app_routes.dart';
import 'package:lab_2_1/data/mock_devices.dart';
import 'package:lab_2_1/data/smart_device.dart';
import 'package:lab_2_1/widgets/device_card.dart';
import 'package:material_ui/material_ui.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<SmartDevice> _devices = List<SmartDevice>.of(mockDevices);

  Future<void> _addDevice() async {
    final SmartDevice? device = await showDialog<SmartDevice>(
      context: context,
      builder: (BuildContext context) => const _AddDeviceDialog(),
    );
    if (device != null && mounted) {
      setState(() => _devices.add(device));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SafeHome'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Профіль',
            onPressed: () =>
                Navigator.pushNamed<void>(context, AppRoutes.profile),
            icon: const Icon(Icons.account_circle_outlined),
          ),
        ],
      ),
      body: LayoutBuilder(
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
                      'Стан безпеки оселі',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Перевіряйте датчики та вчасно реагуйте на загрози.',
                    ),
                    const SizedBox(height: 22),
                    _OverviewCard(
                      onlineCount: _devices
                          .where((SmartDevice device) => device.isOnline)
                          .length,
                      deviceCount: _devices.length,
                      alertCount: _devices
                          .where((SmartDevice device) => device.hasAlert)
                          .length,
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Датчики безпеки',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      itemCount: _devices.length,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 220,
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
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Додати датчик',
        onPressed: _addDevice,
        icon: const Icon(Icons.add),
        label: const Text('Додати датчик'),
      ),
    );
  }
}

class _OverviewCard extends StatelessWidget {
  const _OverviewCard({
    required this.onlineCount,
    required this.deviceCount,
    required this.alertCount,
  });

  final int onlineCount;
  final int deviceCount;
  final int alertCount;

  @override
  Widget build(BuildContext context) {
    final String overallStatus = alertCount > 0
        ? 'Тривога'
        : onlineCount < deviceCount
        ? 'Датчик офлайн'
        : 'Безпечно';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 28,
          runSpacing: 18,
          children: <Widget>[
            _OverviewValue(
              label: 'Датчики онлайн',
              value: '$onlineCount з $deviceCount',
            ),
            _OverviewValue(label: 'Активні загрози', value: '$alertCount'),
            _OverviewValue(label: 'Загальний стан', value: overallStatus),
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

class _AddDeviceDialog extends StatefulWidget {
  const _AddDeviceDialog();

  @override
  State<_AddDeviceDialog> createState() => _AddDeviceDialogState();
}

class _AddDeviceDialogState extends State<_AddDeviceDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _valueController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _roomController.dispose();
    _descriptionController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Заповніть поле';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    Navigator.pop(
      context,
      SmartDevice(
        name: _nameController.text.trim(),
        room: _roomController.text.trim(),
        description: _descriptionController.text.trim(),
        icon: Icons.sensors_outlined,
        isOnline: true,
        value: _valueController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Додати датчик'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Назва датчика'),
              validator: _validateRequired,
              textCapitalization: TextCapitalization.sentences,
            ),
            TextFormField(
              controller: _roomController,
              decoration: const InputDecoration(labelText: 'Кімната або зона'),
              validator: _validateRequired,
              textCapitalization: TextCapitalization.sentences,
            ),
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(labelText: 'Що контролює'),
              validator: _validateRequired,
              textCapitalization: TextCapitalization.sentences,
            ),
            TextFormField(
              controller: _valueController,
              decoration: const InputDecoration(labelText: 'Показники'),
              validator: _validateRequired,
              textCapitalization: TextCapitalization.sentences,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Скасувати'),
        ),
        FilledButton(onPressed: _save, child: const Text('Зберегти датчик')),
      ],
    );
  }
}
