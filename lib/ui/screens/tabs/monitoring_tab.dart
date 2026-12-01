import 'package:flutter_app/domain/models/sensor_reading.dart';
import 'package:flutter_app/ui/widgets/centered_content.dart';
import 'package:flutter_app/ui/widgets/sensor_status_card.dart';
import 'package:material_ui/material_ui.dart';

class MonitoringTab extends StatelessWidget {
  final String broker;
  final String topic;
  final MqttStatus status;
  final SensorReading? latestReading;
  final bool isOffline;
  final VoidCallback onReconnect;

  const MonitoringTab({
    required this.broker,
    required this.topic,
    required this.status,
    required this.latestReading,
    required this.isOffline,
    required this.onReconnect,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return CenteredContent(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SensorStatusCard(
            broker: broker,
            topic: topic,
            status: status,
            latestReading: latestReading,
            isOffline: isOffline,
            onReconnect: onReconnect,
          ),
        ],
      ),
    );
  }
}
