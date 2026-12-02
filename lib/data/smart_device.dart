import 'package:material_ui/material_ui.dart';

class SmartDevice {
  const SmartDevice({
    required this.name,
    required this.room,
    required this.description,
    required this.icon,
    required this.isOnline,
    required this.value,
    this.hasAlert = false,
  });

  final String name;
  final String room;
  final String description;
  final IconData icon;
  final bool isOnline;
  final String value;
  final bool hasAlert;
}
