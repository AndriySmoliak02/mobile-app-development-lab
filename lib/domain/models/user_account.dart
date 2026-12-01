class UserAccount {
  const UserAccount({required this.name, required this.email});

  final String name;
  final String email;

  Map<String, Object?> toJson() => <String, Object?>{
    'name': name,
    'email': email,
  };

  factory UserAccount.fromJson(Map<String, Object?> json) {
    final Object? name = json['name'];
    final Object? email = json['email'];
    if (name is! String || email is! String) {
      throw const FormatException('Invalid user record.');
    }
    return UserAccount(name: name, email: email);
  }
}
