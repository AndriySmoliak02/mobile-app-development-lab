import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:material_ui/material_ui.dart';

class SensorStatusCard extends StatelessWidget {
  final String broker;
  final String topic;
  final MqttStatus status;
  final SensorReading? latestReading;
  final bool isOffline;
  final VoidCallback onReconnect;

  const SensorStatusCard({
    required this.broker,
    required this.topic,
    required this.status,
    required this.latestReading,
    required this.isOffline,
    required this.onReconnect,
    super.key,
  });

  (String label, Color color, IconData icon) _statusPresentation() {
    if (isOffline) {
      return ('Offline', Colors.redAccent, Icons.cloud_off);
    }
    return switch (status) {
      MqttStatus.connected => ('Connected', Colors.green, Icons.cloud_done),
      MqttStatus.connecting => ('Connecting...', Colors.orange, Icons.sync),
      MqttStatus.error => (
        'Connection Error',
        Colors.redAccent,
        Icons.error_outline,
      ),
      MqttStatus.disconnected => ('Disconnected', Colors.grey, Icons.cloud_off),
    };
  }

  String _formatTimestamp(DateTime timestamp) {
    final local = timestamp.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final ss = local.second.toString().padLeft(2, '0');
    return 'Updated: $hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor, statusIcon) = _statusPresentation();
    final reading = latestReading;
    final canReconnect = !isOffline && status != MqttStatus.connecting;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.sensors, color: Colors.teal, size: 22),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Live IoT Sensor',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: statusColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 14, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: TextStyle(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (reading != null)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      reading.payload,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatTimestamp(reading.receivedAt),
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              )
            else
              Text(
                'Waiting for sensor data...',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Topic: $topic',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        'Broker: $broker',
                        style: TextStyle(
                          color: Colors.grey.shade700,
                          fontSize: 12,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: canReconnect ? onReconnect : null,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reconnect'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
