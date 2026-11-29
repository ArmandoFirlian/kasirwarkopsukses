import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/constants/api_constants.dart';

/// Model data user yang sedang login.
class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      role: json['role'] as String,
    );
  }

  final int id;
  final String name;
  final String email;
  final String role;

  bool get isAdmin => role == 'admin';
  bool get isKasir => role == 'kasir';
}

/// Hasil login: token Bearer dan data user.
class AuthResult {
  const AuthResult({required this.token, required this.user});

  final String token;
  final AuthUser user;
}

/// Klien HTTP khusus autentikasi Sanctum.
class AuthService {
  AuthService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Map<String, String> _baseHeaders = {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Login dengan [email] dan [password].
  /// Melempar [Exception] jika kredensial salah atau terjadi kesalahan server.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final response = await _client.post(
      Uri.parse(ApiConstants.login),
      headers: _baseHeaders,
      body: jsonEncode({
        'email': email,
        'password': password,
        'device_name': 'mobile',
      }),
    );

    final body = _decodeOrThrow(response);
    final data = body['data'] as Map<String, dynamic>;

    return AuthResult(
      token: data['token'] as String,
      user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  }

  /// Logout dan hapus token di server.
  Future<void> logout({required String token}) async {
    await _client.post(
      Uri.parse(ApiConstants.logout),
      headers: {
        ..._baseHeaders,
        'Authorization': 'Bearer $token',
      },
    );
  }

  Map<String, dynamic> _decodeOrThrow(http.Response response) {
    Map<String, dynamic> body = const {};
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) body = decoded;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return body;
    }

    final message = body['message'];
    throw Exception(
      message is String && message.isNotEmpty
          ? message
          : 'Terjadi kesalahan (${response.statusCode})',
    );
  }
}
