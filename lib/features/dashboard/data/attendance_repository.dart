import '../../auth/data/auth_api.dart';
import 'attendance_models.dart';

class AttendanceRepository {
  final AuthApi api;
  AttendanceRepository({AuthApi? api}) : api = api ?? AuthApi();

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
