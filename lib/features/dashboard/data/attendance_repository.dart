import '../../auth/data/auth_api.dart';
import '../../auth/data/auth_models.dart';
import 'attendance_models.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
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
    debugPrint('[attendance] submitting attendance request');
    final response = await api.client.send(request);
    final body = await response.stream.bytesToString();
    debugPrint('[attendance] response status=${response.statusCode}, bodyLength=${body.length}');
    final json = body.isEmpty ? <String, dynamic>{} : (jsonDecode(body) as Map).cast<String, dynamic>();
    final responseData = (json['data'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
    final replayed = json['replayed'] == true || responseData['replayed'] == true;
    if (response.statusCode == 409 && replayed) {
      debugPrint('[attendance] conflict resolved as replayed response');
      return AttendanceSubmission.fromJson(json);
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      debugPrint('[attendance] request rejected: status=${response.statusCode}, message=${json['message']}');
      throw AuthException(json['message'] as String? ?? 'Presensi gagal.', statusCode: response.statusCode, code: json['code'] as String? ?? json['error_code'] as String?);
    }
    debugPrint('[attendance] request accepted: responseFields=${json.keys.join(',')}');
    return AttendanceSubmission.fromJson(json);
  }

  Future<({AttendanceScheduleResponse schedules, WorkCalendarDay? today, Map<String, String> recordedTimes})> load({bool retried = false}) async {
    final now = DateTime.now();
    late final Map<String, dynamic> scheduleResponse;
    try {
      scheduleResponse = await api.attendanceSchedules();
    } on AuthException catch (error) {
      // A device can become approved between login and the first dashboard
      // request. Refresh the device authorization once, then retry with the
      // upgraded mobile token instead of leaving the dashboard empty.
      if (!retried && error.statusCode == 403) {
        final device = await api.deviceStatus();
        if (device.mobileAccessGranted || device.status == 'active' || device.status == 'success') {
          return load(retried: true);
        }
      }
      rethrow;
    }
    final calendarResponse = await api.workCalendar(from: now.subtract(const Duration(days: 1)), to: now.add(const Duration(days: 1)));
    final scheduleData = (scheduleResponse['data'] as Map).cast<String, dynamic>();
    final calendarData = (calendarResponse['data'] as Map).cast<String, dynamic>();
    final schedules = AttendanceScheduleResponse.fromJson(scheduleData);
    final historyResponse = await api.attendanceHistory(date: schedules.serverTime);
    final rawHistoryData = historyResponse['data'];
    final historyData = rawHistoryData is Map ? rawHistoryData.cast<String, dynamic>() : const <String, dynamic>{};
    final historyItems = (rawHistoryData is List ? rawHistoryData : null) ??
        (historyData['attendances'] as List?) ??
        (historyData['data'] as List?) ??
        (historyData['items'] as List?) ??
        (historyResponse['attendances'] as List?) ??
        const [];
    final recordedTimes = <String, String>{};
    for (final raw in historyItems) {
      final item = (raw as Map).cast<String, dynamic>();
      final type = item['type'] as String?;
      final recordedAt = DateTime.tryParse(item['recorded_at'] as String? ?? '');
      if (type != null && recordedAt != null) {
        final local = recordedAt.toLocal();
        recordedTimes[type] = '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}:${local.second.toString().padLeft(2, '0')}';
      }
    }
    final todayKey = '${schedules.serverTime.year.toString().padLeft(4, '0')}-${schedules.serverTime.month.toString().padLeft(2, '0')}-${schedules.serverTime.day.toString().padLeft(2, '0')}';
    WorkCalendarDay? today;
    for (final item in (calendarData['days'] as List? ?? const [])) {
      final day = WorkCalendarDay.fromJson((item as Map).cast<String, dynamic>());
      if (day.date == todayKey) today = day;
    }
    return (schedules: schedules, today: today, recordedTimes: recordedTimes);
  }
}
