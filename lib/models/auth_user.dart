/// Model data pengguna yang terautentikasi dari endpoint Auth.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.phoneNumber,
  });

  final String id;
  final String name;
  final String phoneNumber;

  /// Mengubah JSON dari server menjadi objek [AuthUser].
  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
    );
  }
}

/// Hasil respons sukses dari `/auth/register` dan `/auth/login`.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AuthUser user;
}
