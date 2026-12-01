import 'dart:convert';

import 'package:lab_03/data/mock_devices.dart';
import 'package:lab_03/data/smart_device.dart';
import 'package:lab_03/data/storage/string_store.dart';
import 'package:lab_03/domain/repositories/device_repository.dart';

class LocalDeviceRepository implements DeviceRepository {
  const LocalDeviceRepository(this._store);

  final StringStore _store;

  @override
  Future<List<SmartDevice>> getAll(String userId) async {
    final String key = _keyFor(userId);
    final String? encodedDevices;
    try {
      encodedDevices = await _store.read(key);
    } on StorageException catch (error) {
      throw DeviceRepositoryException(error.message);
    }
    if (encodedDevices == null) {
      final List<SmartDevice> initialDevices = List<SmartDevice>.of(
        mockDevices,
      );
      await _save(key, initialDevices);
      return List<SmartDevice>.unmodifiable(initialDevices);
    }
    return List<SmartDevice>.unmodifiable(_decode(encodedDevices));
  }

  @override
  Future<SmartDevice> create(String userId, SmartDevice device) async {
    final String key = _keyFor(userId);
    final List<SmartDevice> devices = await getAll(userId);
    final SmartDevice created = device.copyWith(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
    );
    await _save(key, <SmartDevice>[...devices, created]);
    return created;
  }

  @override
  Future<void> update(String userId, SmartDevice device) async {
    final String key = _keyFor(userId);
    final List<SmartDevice> devices = await getAll(userId);
    final int index = devices.indexWhere(
      (SmartDevice item) => item.id == device.id,
    );
    if (index == -1) {
      throw const DeviceRepositoryException(
        'Пристрій не знайдено. Оновіть список і спробуйте ще раз.',
      );
    }
    final List<SmartDevice> updated = List<SmartDevice>.of(devices);
    updated[index] = device;
    await _save(key, updated);
  }

  @override
  Future<void> delete(String userId, String deviceId) async {
    final String key = _keyFor(userId);
    final List<SmartDevice> devices = await getAll(userId);
    final List<SmartDevice> remaining = devices
        .where((SmartDevice device) => device.id != deviceId)
        .toList();
    if (remaining.length == devices.length) {
      throw const DeviceRepositoryException(
        'Пристрій не знайдено. Оновіть список і спробуйте ще раз.',
      );
    }
    await _save(key, remaining);
  }

  String _keyFor(String userId) => 'devices.${Uri.encodeComponent(userId)}';

  Future<void> _save(String key, List<SmartDevice> devices) async {
    try {
      await _store.write(
        key,
        jsonEncode(
          devices.map((SmartDevice device) => device.toJson()).toList(),
        ),
      );
    } on StorageException catch (error) {
      throw DeviceRepositoryException(error.message);
    }
  }

  List<SmartDevice> _decode(String encodedDevices) {
    try {
      final Object? decoded = jsonDecode(encodedDevices);
      if (decoded is! List<Object?>) {
        throw const FormatException('Expected a list of devices.');
      }
      return decoded.map((Object? item) {
        if (item is! Map<String, Object?>) {
          throw const FormatException('Invalid device record.');
        }
        return SmartDevice.fromJson(item);
      }).toList();
    } on FormatException {
      throw const DeviceRepositoryException(
        'Збережені дані пристроїв пошкоджені.',
      );
    }
  }
}
