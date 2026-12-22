import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const _tokenKey = 'auth_access_token';
  static const _installationKey = 'installation_id';
  static const _userNameKey = 'auth_user_name';
  static const _userNipKey = 'auth_user_nip';
  static const _attendanceNotificationsKey = 'attendance_notifications_enabled';
  final FlutterSecureStorage _storage;

  AuthStorage({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
  Future<void> saveAttendanceNotificationsEnabled(bool value) => _storage.write(key: _attendanceNotificationsKey, value: value.toString());
  Future<bool> readAttendanceNotificationsEnabled() async => (await _storage.read(key: _attendanceNotificationsKey)) == 'true';
  Future<void> saveUser({required String name, required String nip}) async {
    await _storage.write(key: _userNameKey, value: name);
    await _storage.write(key: _userNipKey, value: nip);
  }
  Future<String?> readUserName() => _storage.read(key: _userNameKey);
  Future<String?> readUserNip() => _storage.read(key: _userNipKey);
  Future<void> clearUser() async {
    await _storage.delete(key: _userNameKey);
    await _storage.delete(key: _userNipKey);
  }
  Future<String?> readInstallationId() => _storage.read(key: _installationKey);
  Future<void> saveInstallationId(String value) => _storage.write(key: _installationKey, value: value);
}
