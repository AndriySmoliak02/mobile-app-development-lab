import 'package:flutter_test/flutter_test.dart';
import 'package:lab_04/data/repositories/local_auth_repository.dart';
import 'package:lab_04/data/repositories/local_device_repository.dart';
import 'package:lab_04/data/smart_device.dart';
import 'package:lab_04/data/storage/string_store.dart';
import 'package:lab_04/domain/repositories/auth_repository.dart';
import 'package:material_ui/material_ui.dart';

class _MemoryStringStore implements StringStore {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}

void main() {
  late _MemoryStringStore preferences;
  late _MemoryStringStore secureStorage;
  late LocalAuthRepository authRepository;
  late LocalDeviceRepository deviceRepository;

  setUp(() {
    preferences = _MemoryStringStore();
    secureStorage = _MemoryStringStore();
    authRepository = LocalAuthRepository(preferences, secureStorage);
    deviceRepository = LocalDeviceRepository(preferences);
  });

  test('registration, sign-in and active session persist locally', () async {
    final user = await authRepository.register(
      name: 'Андрій Смоляк',
      email: 'Andrii@example.com',
      password: 'secret123',
    );
    expect(user.email, 'andrii@example.com');
    expect((await authRepository.currentUser())?.name, 'Андрій Смоляк');

    await authRepository.signOut();
    expect(await authRepository.currentUser(), isNull);

    final signedIn = await authRepository.signIn(
      email: 'ANDRII@example.com',
      password: 'secret123',
    );
    expect(signedIn.email, 'andrii@example.com');
    expect((await authRepository.currentUser())?.email, 'andrii@example.com');
  });

  test(
    'registration rejects duplicate accounts and invalid credentials',
    () async {
      await authRepository.register(
        name: 'Андрій',
        email: 'andrii@example.com',
        password: 'secret123',
      );

      await expectLater(
        authRepository.register(
          name: 'Інший',
          email: 'ANDRII@example.com',
          password: 'secret456',
        ),
        throwsA(isA<AuthRepositoryException>()),
      );
      await expectLater(
        authRepository.signIn(
          email: 'andrii@example.com',
          password: 'wrongpass',
        ),
        throwsA(isA<AuthRepositoryException>()),
      );
      await expectLater(
        authRepository.register(
          name: 'Андрій7',
          email: 'other@example.com',
          password: 'secret123',
        ),
        throwsA(isA<AuthRepositoryException>()),
      );
    },
  );

  test('device CRUD changes are persisted and scoped by user', () async {
    final List<SmartDevice> initial = await deviceRepository.getAll(
      'andrii@example.com',
    );
    expect(initial, isNotEmpty);

    final SmartDevice created = await deviceRepository.create(
      'andrii@example.com',
      const SmartDevice(
        id: '',
        name: 'Датчик',
        room: 'Балкон',
        description: 'Контроль температури.',
        icon: Icons.device_thermostat,
        isOn: true,
        value: '18°',
      ),
    );
    await deviceRepository.update(
      'andrii@example.com',
      created.copyWith(name: 'Датчик балкона'),
    );

    final List<SmartDevice> updated = await deviceRepository.getAll(
      'andrii@example.com',
    );
    expect(
      updated.any((SmartDevice item) => item.name == 'Датчик балкона'),
      isTrue,
    );
    expect(
      (await deviceRepository.getAll('another@example.com')).length,
      initial.length,
    );

    await deviceRepository.delete('andrii@example.com', created.id);
    final List<SmartDevice> afterDelete = await deviceRepository.getAll(
      'andrii@example.com',
    );
    expect(
      afterDelete.any((SmartDevice item) => item.id == created.id),
      isFalse,
    );
  });
}
