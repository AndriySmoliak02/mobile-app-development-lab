import 'dart:convert';

import 'package:lab_03/data/storage/string_store.dart';
import 'package:lab_03/domain/models/user_account.dart';
import 'package:lab_03/domain/repositories/auth_repository.dart';
import 'package:lab_03/domain/validators/auth_validator.dart';

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._preferences, this._secureStorage);

  static const String _usersKey = 'auth.users';
  static const String _activeUserKey = 'auth.active_user';

  final StringStore _preferences;
  final StringStore _secureStorage;

  @override
  Future<UserAccount?> currentUser() async {
    final String? email;
    try {
      email = await _preferences.read(_activeUserKey);
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
    if (email == null) {
      return null;
    }

    final List<UserAccount> users = await _readUsers();
    for (final UserAccount user in users) {
      if (user.email == email) {
        return user;
      }
    }

    try {
      await _preferences.delete(_activeUserKey);
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
    return null;
  }

  @override
  Future<UserAccount> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final String? nameError = AuthValidator.validateName(name);
    final String? emailError = AuthValidator.validateEmail(email);
    final String? passwordError = AuthValidator.validatePassword(password);
    if (nameError != null || emailError != null || passwordError != null) {
      throw AuthRepositoryException(nameError ?? emailError ?? passwordError!);
    }

    final String normalizedEmail = email.trim().toLowerCase();
    final List<UserAccount> users = await _readUsers();
    if (users.any((UserAccount user) => user.email == normalizedEmail)) {
      throw const AuthRepositoryException(
        'Акаунт із такою електронною поштою вже існує.',
      );
    }

    final UserAccount account = UserAccount(
      name: name.trim(),
      email: normalizedEmail,
    );
    final String credentialKey = _credentialKey(normalizedEmail);
    bool credentialStored = false;
    bool usersStored = false;
    try {
      await _secureStorage.write(credentialKey, password);
      credentialStored = true;
      users.add(account);
      await _writeUsers(users);
      usersStored = true;
      await _preferences.write(_activeUserKey, normalizedEmail);
      return account;
    } on StorageException catch (error) {
      String? rollbackError;
      if (usersStored) {
        users.removeWhere((UserAccount user) => user.email == normalizedEmail);
        try {
          await _writeUsers(users);
        } on StorageException catch (cleanupError) {
          rollbackError = cleanupError.message;
        }
      }
      if (credentialStored) {
        try {
          await _secureStorage.delete(credentialKey);
        } on StorageException catch (cleanupError) {
          rollbackError = cleanupError.message;
        }
      }
      if (rollbackError != null) {
        throw AuthRepositoryException(
          '${error.message} Відкат також не вдався: $rollbackError',
        );
      }
      throw AuthRepositoryException(error.message);
    }
  }

  @override
  Future<UserAccount> signIn({
    required String email,
    required String password,
  }) async {
    final String normalizedEmail = email.trim().toLowerCase();
    final String? emailError = AuthValidator.validateEmail(normalizedEmail);
    final String? passwordError = AuthValidator.validatePassword(password);
    if (emailError != null || passwordError != null) {
      throw AuthRepositoryException(emailError ?? passwordError!);
    }

    final List<UserAccount> users = await _readUsers();
    UserAccount? account;
    for (final UserAccount user in users) {
      if (user.email == normalizedEmail) {
        account = user;
        break;
      }
    }

    final String? savedPassword;
    try {
      savedPassword = await _secureStorage.read(
        _credentialKey(normalizedEmail),
      );
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
    if (account == null || savedPassword == null || savedPassword != password) {
      throw const AuthRepositoryException(
        'Електронна пошта або пароль неправильні.',
      );
    }

    try {
      await _preferences.write(_activeUserKey, normalizedEmail);
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
    return account;
  }

  @override
  Future<void> signOut() async {
    try {
      await _preferences.delete(_activeUserKey);
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
  }

  Future<List<UserAccount>> _readUsers() async {
    final String? rawUsers;
    try {
      rawUsers = await _preferences.read(_usersKey);
    } on StorageException catch (error) {
      throw AuthRepositoryException(error.message);
    }
    if (rawUsers == null) {
      return <UserAccount>[];
    }

    try {
      final Object? decoded = jsonDecode(rawUsers);
      if (decoded is! List<Object?>) {
        throw const FormatException('Expected a list of users.');
      }
      return decoded.map((Object? item) {
        if (item is! Map<String, Object?>) {
          throw const FormatException('Invalid user record.');
        }
        return UserAccount.fromJson(item);
      }).toList();
    } on FormatException {
      throw const AuthRepositoryException(
        'Локальні дані облікових записів пошкоджені.',
      );
    }
  }

  Future<void> _writeUsers(List<UserAccount> users) async {
    await _preferences.write(
      _usersKey,
      jsonEncode(users.map((UserAccount user) => user.toJson()).toList()),
    );
  }

  String _credentialKey(String email) => 'auth.password.$email';
}
