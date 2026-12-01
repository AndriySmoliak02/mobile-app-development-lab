import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:material_ui/material_ui.dart';

class SensorStatusCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final MqttStatus status;
  final SensorReading? latestReading;
  final bool isOffline;
  final VoidCallback onReconnect;

  const SensorStatusCard({
    required this.title,
    required this.icon,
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
    return 'Last received: $hh:$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final (statusLabel, statusColor, statusIcon) = _statusPresentation();
    final reading = latestReading;
    final isConnected = !isOffline && status == MqttStatus.connected;
    final canReconnect = !isOffline && status != MqttStatus.connecting;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, color: Colors.teal, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              title,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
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
                      const SizedBox(height: 8),
                      Text(
                        reading != null
                            ? _formatTimestamp(reading.receivedAt)
                            : 'Waiting for sensor data...',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    reading?.payload ?? '--',
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: reading == null ? Colors.grey.shade400 : null,
                    ),
                  ),
                ),
              ],
            ),
            if (!isConnected) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: canReconnect ? onReconnect : null,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: const Text('Reconnect'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
