import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../core/config/api_config.dart';
import 'auth_models.dart';
import 'auth_storage.dart';

class AuthApi {
  final http.Client client;
  final AuthStorage storage;
  bool _recovering = false;
  AuthApi({http.Client? client, AuthStorage? storage}) : client = client ?? http.Client(), storage = storage ?? AuthStorage();

  Future<String> installationId() async {
    final existing = await storage.readInstallationId();
    if (existing != null && existing.length >= 16) return existing;
    final value = const Uuid().v4();
    await storage.saveInstallationId(value);
    return value;
  }

  Future<String> deviceName() async {
    if (!Platform.isAndroid) return 'Flutter device';
    final info = await DeviceInfoPlugin().androidInfo;
    return '${info.manufacturer} ${info.model}'.trim();
  }

  Future<AuthSession> login({required String nip, required String pin}) async {
    final response = await _request('POST', '/api/v1/auth/login', body: {
      'nip': nip.trim(), 'pin': pin, 'installation_id': await installationId(),
      'device_name': await deviceName(), 'platform': 'android',
    }, withAuth: false);
    final session = AuthSession.fromJson(response['data'] as Map<String, dynamic>);
    await storage.saveToken(session.accessToken);
    await storage.saveUser(name: session.user.name, nip: session.user.nip);
    await storage.saveRequiresPinChange(session.requiresPinChange);
    return session;
  }

  Future<AuthSession> changeInitialPin(String pin, String confirmation) async {
    final response = await _request('PUT', '/api/v1/account/pin', body: {'pin': pin, 'pin_confirmation': confirmation});
    final rawData = response['data'];
    final data = rawData is Map ? rawData.cast<String, dynamic>() : response;
    final parsed = AuthSession.fromJson(data);
    final existingToken = await storage.readToken();
    final storedName = await storage.readUserName() ?? '';
    final storedNip = await storage.readUserNip() ?? '';
    final session = AuthSession(
      accessToken: parsed.accessToken.isNotEmpty ? parsed.accessToken : (existingToken ?? ''),
      requiresPinChange: false,
      user: parsed.user.nip.isNotEmpty ? parsed.user : AuthUser(id: 0, name: storedName, nip: storedNip),
      device: parsed.device,
    );
    if (parsed.accessToken.isNotEmpty) await storage.saveToken(parsed.accessToken);
    await storage.saveUser(name: session.user.name, nip: session.user.nip);
    await storage.saveRequiresPinChange(false);
    return session;
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String confirmation,
  }) async {
    await _request('PUT', '/api/v1/account/password', body: {
      'current_password': currentPassword,
      'password': password,
      'password_confirmation': confirmation,
    });
  }

  Future<DeviceInfo> deviceStatus() async {
    final response = await _request('GET', '/api/v1/auth/device-status');
    return DeviceInfo.fromJson((response['data'] as Map).cast<String, dynamic>());
  }

  Future<void> logout() async {
    try { await _request('POST', '/api/v1/auth/logout'); } finally { await storage.clearToken(); await storage.clearUser(); }
  }

  Future<Map<String, dynamic>> attendanceSchedules() async {
    return _request('GET', '/api/v1/attendance-schedules');
  }

  Future<Map<String, dynamic>> attendanceHistory({required DateTime date}) async {
    final value = '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    return _request('GET', '/api/v1/account/attendances?start_date=$value&end_date=$value&per_page=100');
  }

  Future<Map<String, dynamic>> workCalendar({required DateTime from, required DateTime to}) async {
    String date(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    return _request('GET', '/api/v1/work-calendar?from=${date(from)}&to=${date(to)}');
  }

  Future<Map<String, dynamic>> networkChallenge() => _request('POST', '/api/v1/network/challenges');

  Future<Map<String, dynamic>> verifyNetworkChallenge(String challengeId, String signature) =>
      _request('POST', '/api/v1/network/challenges/$challengeId/verify', body: {'signature': signature});

  Future<Map<String, dynamic>> _request(String method, String path, {Map<String, dynamic>? body, bool withAuth = true, bool retry = true}) async {
    final headers = {'Accept': 'application/json', 'Content-Type': 'application/json', 'X-Installation-ID': await installationId()};
    if (withAuth) { final token = await storage.readToken(); if (token != null) headers['Authorization'] = 'Bearer $token'; }
    final request = http.Request(method, Uri.parse('${ApiConfig.baseUrl}$path'))..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);
    late http.StreamedResponse response;
    try {
      response = await client.send(request);
    } on SocketException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet dan alamat API.',
      );
    } on http.ClientException {
      throw const AuthException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet dan alamat API.',
      );
    }
    final text = await response.stream.bytesToString();
    Map<String, dynamic> json = {};
    if (text.isNotEmpty) { try { json = (jsonDecode(text) as Map).cast<String, dynamic>(); } catch (_) {} }
    if (response.statusCode == 401 && withAuth && retry && !_recovering) {
      _recovering = true;
      await storage.clearToken();
      _recovering = false;
      throw const AuthException('Sesi telah berakhir. Silakan login kembali.', statusCode: 401);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final retryAfter = int.tryParse(response.headers['retry-after'] ?? '');
      throw AuthException(json['message'] as String? ?? 'Terjadi kesalahan pada server.', statusCode: response.statusCode, code: json['code'] as String? ?? json['error_code'] as String?, retryAfter: retryAfter == null ? null : Duration(seconds: retryAfter));
    }
    return json;
  }
}
