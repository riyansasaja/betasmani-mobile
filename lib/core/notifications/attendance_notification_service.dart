import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../features/dashboard/data/attendance_models.dart';

class AttendanceNotificationService {
  AttendanceNotificationService._();

  static final AttendanceNotificationService instance = AttendanceNotificationService._();
  static const _enabledKey = 'attendance_notifications_enabled';
  static const _channelId = 'attendance_periods';
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  SharedPreferences? _preferences;
  List<AttendanceSchedule> _lastSchedules = const [];

  Future<void> initialize() async {
    tz.initializeTimeZones();
    _preferences = await SharedPreferences.getInstance();
    const android = AndroidInitializationSettings('ic_notification');
    const settings = InitializationSettings(
      android: android,
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _channelId,
          'Periode presensi',
          description: 'Pengingat ketika periode presensi dibuka',
          importance: Importance.high,
        ));
  }

  bool get isEnabled => _preferences?.getBool(_enabledKey) ?? false;

  Future<bool> setEnabled(bool enabled) async {
    if (enabled) {
      final granted = await _requestPermission();
      if (!granted) return false;
    }
    await _preferences?.setBool(_enabledKey, enabled);
    if (enabled) {
      await syncSchedules(_lastSchedules);
    } else {
      await cancelAll();
    }
    return true;
  }

  Future<bool> _requestPermission() async {
    final android = await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    final ios = await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    return (android ?? ios ?? true);
  }

  Future<void> syncSchedules(List<AttendanceSchedule> schedules) async {
    _lastSchedules = List<AttendanceSchedule>.of(schedules);
    if (!isEnabled) return;
    await cancelAll();
    final now = DateTime.now();
    for (final schedule in schedules) {
      final seconds = schedule.secondsUntilChange;
      if (schedule.status != 'upcoming' || seconds == null || seconds <= 0) continue;
      final when = tz.TZDateTime.from(now.add(Duration(seconds: seconds)), tz.local);
      await _plugin.zonedSchedule(
        _notificationId(schedule.type),
        'Periode presensi dibuka',
        '${schedule.label} sudah dapat dilakukan.',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Periode presensi',
            channelDescription: 'Pengingat ketika periode presensi dibuka',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        // Inexact scheduling does not require the special Android exact-alarm
        // permission and is sufficient for an attendance reminder.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  int _notificationId(String type) => type.codeUnits.fold(0, (value, unit) => value * 31 + unit) & 0x7fffffff;
}
