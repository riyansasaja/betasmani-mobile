import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthStorage {
  static const _tokenKey = 'auth_access_token';
  static const _installationKey = 'installation_id';
  static const _userNameKey = 'auth_user_name';
  static const _userNipKey = 'auth_user_nip';
  static const _requiresPinChangeKey = 'requires_pin_change';
  final FlutterSecureStorage _storage;

  AuthStorage({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  Future<String?> readToken() => _storage.read(key: _tokenKey);
  Future<void> saveToken(String token) => _storage.write(key: _tokenKey, value: token);
  Future<void> saveRequiresPinChange(bool value) => _storage.write(key: _requiresPinChangeKey, value: value.toString());
  Future<bool> readRequiresPinChange() async => (await _storage.read(key: _requiresPinChangeKey)) == 'true';
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
  Future<void> saveUser({required String name, required String nip}) async {
    await _storage.write(key: _userNameKey, value: name);
    await _storage.write(key: _userNipKey, value: nip);
  }
  Future<String?> readUserName() => _storage.read(key: _userNameKey);
  Future<String?> readUserNip() => _storage.read(key: _userNipKey);
  Future<void> clearUser() async {
    await _storage.delete(key: _userNameKey);
    await _storage.delete(key: _userNipKey);
    await _storage.delete(key: _requiresPinChangeKey);
  }
  Future<String?> readInstallationId() => _storage.read(key: _installationKey);
  Future<void> saveInstallationId(String value) => _storage.write(key: _installationKey, value: value);
}
