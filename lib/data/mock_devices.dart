import 'package:lab_2_1/data/smart_device.dart';
import 'package:material_ui/material_ui.dart';

const List<SmartDevice> mockDevices = <SmartDevice>[
  SmartDevice(
    name: 'Датчик диму',
    room: 'Кухня',
    description: 'Контролює появу диму та ранні ознаки займання.',
    icon: Icons.local_fire_department_outlined,
    isOnline: true,
    value: 'Диму не виявлено',
  ),
  SmartDevice(
    name: 'Датчик протікання',
    room: 'Ванна кімната',
    description: 'Виявляє воду на підлозі та попереджає про витік.',
    icon: Icons.water_drop_outlined,
    isOnline: true,
    value: 'Сухо',
  ),
  SmartDevice(
    name: 'Датчик газу',
    room: 'Кухня',
    description: 'Стежить за концентрацією побутового газу.',
    icon: Icons.warning_amber_outlined,
    isOnline: true,
    value: 'Перевищено норму',
    hasAlert: true,
  ),
  SmartDevice(
    name: 'Датчик дверей',
    room: 'Передпокій',
    description: 'Повідомляє про відкриття вхідних дверей.',
    icon: Icons.door_front_door_outlined,
    isOnline: true,
    value: 'Зачинені',
  ),
  SmartDevice(
    name: 'Датчик руху',
    room: 'Вітальня',
    description: 'Відстежує рух у кімнаті під час охорони.',
    icon: Icons.sensors_outlined,
    isOnline: false,
    value: 'Немає даних',
  ),
];
