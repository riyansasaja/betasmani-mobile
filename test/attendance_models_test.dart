import 'package:flutter_test/flutter_test.dart';
import 'package:my_slicing_app/features/dashboard/data/attendance_models.dart';

void main() {
  test('parses a recorded attendance response and replay', () {
    final result = AttendanceSubmission.fromJson({
      'data': {
        'recorded_at': '2026-12-16T08:01:02+08:00',
        'punctuality': 'on_time',
        'next_type': 'keluar_istirahat',
      },
    });
    expect(result.replayed, isFalse);
    expect(result.recordedAt?.hour, 8);
    expect(result.punctuality, 'on_time');
    expect(result.nextType, 'keluar_istirahat');

    expect(AttendanceSubmission.fromJson({'replayed': true}).replayed, isTrue);
  });

  test('parses API V2 schedule status and punctuality', () {
    final response = AttendanceScheduleResponse.fromJson({
      'server_time': '2026-12-11T07:29:49+08:00',
      'timezone': 'Asia/Makassar',
      'schedules': [
        {
          'type': 'datang',
          'label': 'Datang',
          'status': 'available',
          'available': true,
          'punctuality': 'late',
          'seconds_until_change': 120,
        },
      ],
    });

    expect(response.timezone, 'Asia/Makassar');
    expect(response.serverTime.hour, 7);
    expect(response.schedules.single.status, 'available');
    expect(response.schedules.single.punctuality, 'late');
    expect(response.schedules.single.secondsUntilChange, 120);
  });

  test('parses non-working calendar day', () {
    final day = WorkCalendarDay.fromJson({
      'date': '2026-12-11',
      'is_working_day': false,
      'day_type': 'holiday',
    });

    expect(day.isWorkingDay, isFalse);
    expect(day.dayType, 'holiday');
  });
}
