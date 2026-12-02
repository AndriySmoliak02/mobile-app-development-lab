import 'package:lab_04/domain/models/user_account.dart';

abstract interface class AuthRepository {
  Future<UserAccount?> currentUser();

  Future<UserAccount> register({
    required String name,
    required String email,
    required String password,
  });

  Future<UserAccount> signIn({required String email, required String password});

  Future<void> signOut();
}

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}
