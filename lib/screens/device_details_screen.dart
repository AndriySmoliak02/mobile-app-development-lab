import 'package:lab_2_1/data/smart_device.dart';
import 'package:material_ui/material_ui.dart';

class DeviceDetailsScreen extends StatelessWidget {
  const DeviceDetailsScreen({required this.device, super.key});

  final SmartDevice device;

  @override
  Widget build(BuildContext context) {
    final Color accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      appBar: AppBar(title: Text(device.name)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: accent.withValues(alpha: 0.1),
                      foregroundColor: accent,
                      child: Icon(device.icon, size: 32),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      device.name,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 6),
                    Text(device.room),
                    const SizedBox(height: 18),
                    Text(device.description),
                    const SizedBox(height: 24),
                    _DeviceInfoRow(
                      label: 'Показники датчика',
                      value: device.value,
                      valueColor: device.hasAlert
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                    const SizedBox(height: 16),
                    _DeviceInfoRow(
                      label: 'Зв’язок із датчиком',
                      value: device.isOnline ? 'Онлайн' : 'Немає зв’язку',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeviceInfoRow extends StatelessWidget {
  const _DeviceInfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: valueColor, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
