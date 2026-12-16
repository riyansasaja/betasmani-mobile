import '../../auth/data/auth_api.dart';
import '../../auth/data/auth_models.dart';
import 'attendance_models.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';
import '../../../core/config/api_config.dart';
import '../../network/data/network_validation_api.dart';
import '../../network/data/network_models.dart';

class AttendanceRepository {
  final AuthApi api;
  AttendanceRepository({AuthApi? api}) : api = api ?? AuthApi();

  Future<AttendanceSubmission> validateAndSubmit({required String type, String? idempotencyKey, DateTime? deviceTime, NetworkValidationApi? validator}) async {
    final proof = await (validator ?? NetworkValidationApi(auth: api)).validate();
    return submit(type: type, proof: proof, idempotencyKey: idempotencyKey, deviceTime: deviceTime);
  }

  Future<AttendanceSubmission> submit({required String type, required NetworkProof proof, String? idempotencyKey, DateTime? deviceTime}) async {
    if (proof.expiresAt.isBefore(DateTime.now().toUtc())) throw const NetworkException(NetworkError.invalidProof, 'Bukti jaringan sudah kedaluwarsa.');
    final key = idempotencyKey ?? const Uuid().v4();
    final token = await api.storage.readToken();
    final request = http.Request('POST', Uri.parse('${ApiConfig.baseUrl}/api/v1/attendances'));
    request.headers.addAll({'Accept': 'application/json', 'Content-Type': 'application/json', 'X-Installation-ID': await api.installationId(), 'Authorization': 'Bearer $token', 'Idempotency-Key': key});
    request.body = jsonEncode({'type': type, 'network_proof': proof.value, if (deviceTime != null) 'device_time': deviceTime.toUtc().toIso8601String()});
    final response = await api.client.send(request);
    final body = await response.stream.bytesToString();
    final json = body.isEmpty ? <String, dynamic>{} : (jsonDecode(body) as Map).cast<String, dynamic>();
    if (response.statusCode < 200 || response.statusCode >= 300) throw AuthException(json['message'] as String? ?? 'Presensi gagal.', statusCode: response.statusCode);
    return AttendanceSubmission.fromJson(json);
  }

  Future<({AttendanceScheduleResponse schedules, WorkCalendarDay? today})> load() async {
    final now = DateTime.now();
    final scheduleResponse = await api.attendanceSchedules();
    final calendarResponse = await api.workCalendar(from: now.subtract(const Duration(days: 1)), to: now.add(const Duration(days: 1)));
    final scheduleData = (scheduleResponse['data'] as Map).cast<String, dynamic>();
    final calendarData = (calendarResponse['data'] as Map).cast<String, dynamic>();
    final schedules = AttendanceScheduleResponse.fromJson(scheduleData);
    final todayKey = '${schedules.serverTime.year.toString().padLeft(4, '0')}-${schedules.serverTime.month.toString().padLeft(2, '0')}-${schedules.serverTime.day.toString().padLeft(2, '0')}';
    WorkCalendarDay? today;
    for (final item in (calendarData['days'] as List? ?? const [])) {
      final day = WorkCalendarDay.fromJson((item as Map).cast<String, dynamic>());
      if (day.date == todayKey) today = day;
    }
    return (schedules: schedules, today: today);
  }
}
