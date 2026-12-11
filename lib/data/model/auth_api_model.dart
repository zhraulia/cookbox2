import '../../domain/models/auth_user.dart';

/// DTO respons profil pengguna dari API Auth (`/auth/me`, `/auth/login`, `/auth/register`).
class AuthUserApiModel {
  const AuthUserApiModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
  });

  final String id;
  final String name;
  final String phoneNumber;

  factory AuthUserApiModel.fromJson(Map<String, dynamic> json) {
    return AuthUserApiModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      phoneNumber: json['phoneNumber']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phoneNumber': phoneNumber,
  };

  AuthUser toDomain() {
    return AuthUser(id: id, name: name, phoneNumber: phoneNumber);
  }
}

/// DTO respons login/register berisi token JWT dan data pengguna.
class AuthResponseApiModel {
  const AuthResponseApiModel({required this.token, required this.user});

  final String token;
  final AuthUserApiModel user;

  factory AuthResponseApiModel.fromJson(Map<String, dynamic> json) {
    final token = json['token']?.toString() ?? '';
    final userRaw = json['user'];
    if (token.isEmpty || userRaw is! Map<String, dynamic>) {
      throw const FormatException('Data autentikasi dari server tidak lengkap.');
    }
    return AuthResponseApiModel(
      token: token,
      user: AuthUserApiModel.fromJson(userRaw),
    );
  }

  Map<String, dynamic> toJson() => {
    'token': token,
    'user': user.toJson(),
  };

  AuthResult toDomain() {
    return AuthResult(token: token, user: user.toDomain());
  }
}

/// DTO payload request `POST /auth/login`.
class LoginRequestApiModel {
  const LoginRequestApiModel({
    required this.phoneNumber,
    required this.password,
  });

  final String phoneNumber;
  final String password;

  Map<String, dynamic> toJson() => {
    'phoneNumber': phoneNumber,
    'password': password,
  };
}

/// DTO payload request `POST /auth/register`.
class RegisterRequestApiModel {
  const RegisterRequestApiModel({
    required this.name,
    required this.phoneNumber,
    required this.password,
  });

  final String name;
  final String phoneNumber;
  final String password;

  Map<String, dynamic> toJson() => {
    'name': name,
    'phoneNumber': phoneNumber,
    'password': password,
  };
}

/// DTO payload request `POST /devices`.
class RegisterDeviceRequestApiModel {
  const RegisterDeviceRequestApiModel({
    required this.deviceId,
    required this.platform,
  });

  final String deviceId;
  final String platform;

  Map<String, dynamic> toJson() => {
    'deviceId': deviceId,
    'platform': platform,
  };
}
