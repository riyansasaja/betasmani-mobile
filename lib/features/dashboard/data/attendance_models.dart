class AttendanceSchedule {
  final String type;
  final String label;
  final String status;
  final bool available;
  final String? punctuality;
  final int? secondsUntilChange;

  const AttendanceSchedule({required this.type, required this.label, required this.status, required this.available, this.punctuality, this.secondsUntilChange});

  factory AttendanceSchedule.fromJson(Map<String, dynamic> json) => AttendanceSchedule(
        type: json['type'] as String? ?? '',
        label: json['label'] as String? ?? json['type'] as String? ?? '-',
        status: json['status'] as String? ?? 'disabled',
        available: json['available'] as bool? ?? false,
        punctuality: json['punctuality'] as String?,
        secondsUntilChange: (json['seconds_until_change'] as num?)?.toInt(),
      );
}

class AttendanceSubmission {
  final bool replayed;
  final DateTime? recordedAt;
  final String? punctuality;
  final String? nextType;

  const AttendanceSubmission({this.replayed = false, this.recordedAt, this.punctuality, this.nextType});

  factory AttendanceSubmission.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? json;
    return AttendanceSubmission(
      replayed: json['replayed'] == true || data['replayed'] == true,
      recordedAt: DateTime.tryParse(data['recorded_at'] as String? ?? ''),
      punctuality: data['punctuality'] as String?,
      nextType: data['next_type'] as String?,
    );
  }
}

class AttendanceScheduleResponse {
  final DateTime serverTime;
  final String timezone;
  final List<AttendanceSchedule> schedules;

  const AttendanceScheduleResponse({required this.serverTime, required this.timezone, required this.schedules});

  factory AttendanceScheduleResponse.fromJson(Map<String, dynamic> json) => AttendanceScheduleResponse(
        serverTime: _serverWallClock(json['server_time'] as String, json['timezone'] as String? ?? 'Asia/Makassar'),
        timezone: json['timezone'] as String? ?? 'Asia/Makassar',
        schedules: ((json['schedules'] as List?) ?? const [])
            .map((item) => AttendanceSchedule.fromJson((item as Map).cast<String, dynamic>()))
            .toList(),
      );

  static DateTime _serverWallClock(String value, String timezone) {
    final instant = DateTime.parse(value).toUtc();
    final offsetHours = switch (timezone) {
      'Asia/Jakarta' => 7,
      'Asia/Makassar' || 'Asia/Jayapura' => 8,
      'Asia/Singapore' => 8,
      _ => _offsetFromTimestamp(value),
    };
    return instant.add(Duration(hours: offsetHours));
  }

  static int _offsetFromTimestamp(String value) {
    final match = RegExp(r'([+-])(\d{2}):(\d{2})$').firstMatch(value);
    if (match == null) return 0;
    final minutes = int.parse(match.group(2)!) * 60 + int.parse(match.group(3)!);
    return (match.group(1) == '-' ? -minutes : minutes) ~/ 60;
  }
}

class WorkCalendarDay {
  final String date;
  final bool isWorkingDay;
  final String dayType;

  const WorkCalendarDay({required this.date, required this.isWorkingDay, required this.dayType});

  factory WorkCalendarDay.fromJson(Map<String, dynamic> json) => WorkCalendarDay(
        date: json['date'] as String,
        isWorkingDay: json['is_working_day'] as bool? ?? false,
        dayType: json['day_type'] as String? ?? 'holiday',
      );
}
