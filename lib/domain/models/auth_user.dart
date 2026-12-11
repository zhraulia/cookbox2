/// Model domain pengguna yang terautentikasi.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.phoneNumber,
  });

  final String id;
  final String name;
  final String phoneNumber;
}

/// Model domain hasil autentikasi sukses (token + profil pengguna).
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AuthUser user;
}
