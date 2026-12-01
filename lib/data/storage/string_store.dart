import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class StringStore {
  Future<String?> read(String key);

  Future<void> write(String key, String value);

  Future<void> delete(String key);
}

class StorageException implements Exception {
  const StorageException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SharedPreferencesStringStore implements StringStore {
  const SharedPreferencesStringStore(this._preferences);

  final SharedPreferences _preferences;

  @override
  Future<String?> read(String key) async => _preferences.getString(key);

  @override
  Future<void> write(String key, String value) async {
    final bool saved = await _preferences.setString(key, value);
    if (!saved) {
      throw const StorageException('Не вдалося зберегти локальні дані.');
    }
  }

  @override
  Future<void> delete(String key) async {
    final bool removed = await _preferences.remove(key);
    if (!removed && _preferences.containsKey(key)) {
      throw const StorageException('Не вдалося видалити локальні дані.');
    }
  }
}

class SecureStringStore implements StringStore {
  const SecureStringStore(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on PlatformException {
      throw const StorageException(
        'Не вдалося прочитати облікові дані із захищеного сховища.',
      );
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } on PlatformException {
      throw const StorageException(
        'Не вдалося зберегти облікові дані у захищеному сховищі.',
      );
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } on PlatformException {
      throw const StorageException(
        'Не вдалося видалити облікові дані із захищеного сховища.',
      );
    }
  }
}
