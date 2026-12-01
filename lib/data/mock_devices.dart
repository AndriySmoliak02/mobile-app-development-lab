import 'package:lab_03/data/smart_device.dart';
import 'package:material_ui/material_ui.dart';

const List<SmartDevice> mockDevices = <SmartDevice>[
  SmartDevice(
    id: 'thermostat',
    name: 'Термостат',
    room: 'Вітальня',
    description: 'Підтримує комфортну температуру в оселі.',
    icon: Icons.thermostat,
    isOn: true,
    value: '21°',
  ),
  SmartDevice(
    id: 'lighting',
    name: 'Освітлення',
    room: 'Кухня',
    description: 'Розумна лампа з регулюванням яскравості.',
    icon: Icons.lightbulb_outline,
    isOn: true,
    value: '80%',
  ),
  SmartDevice(
    id: 'air-purifier',
    name: 'Очищувач повітря',
    room: 'Спальня',
    description: 'Фільтрує повітря та показує його якість.',
    icon: Icons.air,
    isOn: false,
    value: 'Авто',
  ),
  SmartDevice(
    id: 'door-lock',
    name: 'Замок',
    room: 'Передпокій',
    description: 'Електронний замок вхідних дверей.',
    icon: Icons.lock_outline,
    isOn: true,
    value: 'Замкнено',
  ),
  SmartDevice(
    id: 'camera',
    name: 'Камера',
    room: 'Подвір’я',
    description: 'Камера безпеки з нічним режимом.',
    icon: Icons.videocam_outlined,
    isOn: true,
    value: 'Онлайн',
  ),
];
