import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../data/services/auth_service.dart';

/// Status autentikasi aplikasi.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Mengelola state login/logout dan persistensi token via flutter_secure_storage.
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? authService, FlutterSecureStorage? storage})
    : _authService = authService ?? AuthService(),
      _storage = storage ?? const FlutterSecureStorage();

  static const _keyToken = 'auth_token';
  static const _keyRole = 'auth_role';
  static const _keyName = 'auth_name';
  static const _keyEmail = 'auth_email';
  static const _keyId = 'auth_id';

  final AuthService _authService;
  final FlutterSecureStorage _storage;

  AuthStatus _status = AuthStatus.unknown;
  AuthUser? _user;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  AuthStatus get status => _status;
  AuthUser? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _status == AuthStatus.authenticated;

  /// Cek token tersimpan saat aplikasi pertama dibuka.
  Future<void> loadAuthState() async {
    final token = await _storage.read(key: _keyToken);
    final role = await _storage.read(key: _keyRole);
    final name = await _storage.read(key: _keyName);
    final email = await _storage.read(key: _keyEmail);
    final idStr = await _storage.read(key: _keyId);

    if (token != null && role != null && name != null && email != null) {
      _token = token;
      _user = AuthUser(
        id: int.tryParse(idStr ?? '') ?? 0,
        name: name,
        email: email,
        role: role,
      );
      _status = AuthStatus.authenticated;
    } else {
      _status = AuthStatus.unauthenticated;
    }
    notifyListeners();
  }

  /// Login dengan email dan password.
  Future<bool> login({required String email, required String password}) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.login(email: email, password: password);

      // Simpan ke secure storage
      await _storage.write(key: _keyToken, value: result.token);
      await _storage.write(key: _keyRole, value: result.user.role);
      await _storage.write(key: _keyName, value: result.user.name);
      await _storage.write(key: _keyEmail, value: result.user.email);
      await _storage.write(key: _keyId, value: result.user.id.toString());

      _token = result.token;
      _user = result.user;
      _status = AuthStatus.authenticated;
      return true;
    } catch (e) {
      _errorMessage = e.toString().replaceFirst('Exception: ', '');
      _status = AuthStatus.unauthenticated;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Logout: hapus token dari server dan storage lokal.
  Future<void> logout() async {
    if (_token != null) {
      try {
        await _authService.logout(token: _token!);
      } catch (_) {
        // Lanjutkan logout lokal meski server error
      }
    }

    await _storage.deleteAll();
    _token = null;
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }

  /// Dipanggil saat server mengembalikan 401 — paksa logout lokal.
  Future<void> forceLogout() async {
    await _storage.deleteAll();
    _token = null;
    _user = null;
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
