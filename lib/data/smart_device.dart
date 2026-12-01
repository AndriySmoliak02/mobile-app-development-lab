import 'package:material_ui/material_ui.dart';

class SmartDevice {
  const SmartDevice({
    required this.id,
    required this.name,
    required this.room,
    required this.description,
    required this.icon,
    required this.isOn,
    required this.value,
  });

  final String id;
  final String name;
  final String room;
  final String description;
  final IconData icon;
  final bool isOn;
  final String value;

  static const Map<String, IconData> _iconsByName = <String, IconData>{
    'thermostat': Icons.thermostat,
    'lightbulb': Icons.lightbulb_outline,
    'air': Icons.air,
    'lock': Icons.lock_outline,
    'camera': Icons.videocam_outlined,
    'other': Icons.devices_other_outlined,
  };

  SmartDevice copyWith({
    String? id,
    String? name,
    String? room,
    String? description,
    IconData? icon,
    bool? isOn,
    String? value,
  }) {
    return SmartDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      room: room ?? this.room,
      description: description ?? this.description,
      icon: icon ?? this.icon,
      isOn: isOn ?? this.isOn,
      value: value ?? this.value,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'name': name,
    'room': room,
    'description': description,
    'icon': _iconName,
    'isOn': isOn,
    'value': value,
  };

  factory SmartDevice.fromJson(Map<String, Object?> json) {
    final Object? id = json['id'];
    final Object? name = json['name'];
    final Object? room = json['room'];
    final Object? description = json['description'];
    final Object? iconName = json['icon'];
    final Object? isOn = json['isOn'];
    final Object? value = json['value'];
    if (id is! String ||
        name is! String ||
        room is! String ||
        description is! String ||
        iconName is! String ||
        isOn is! bool ||
        value is! String) {
      throw const FormatException('Invalid smart device record.');
    }

    return SmartDevice(
      id: id,
      name: name,
      room: room,
      description: description,
      icon: _iconsByName[iconName] ?? Icons.devices_other_outlined,
      isOn: isOn,
      value: value,
    );
  }

  String get _iconName {
    for (final MapEntry<String, IconData> entry in _iconsByName.entries) {
      if (entry.value == icon) {
        return entry.key;
      }
    }
    return 'other';
  }
}
