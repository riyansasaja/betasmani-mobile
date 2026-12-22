import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:flutter/foundation.dart';
import '../../auth/data/auth_storage.dart';
import '../../dashboard/data/attendance_models.dart';

class LocalNotificationService {
  LocalNotificationService._();
  static final instance = LocalNotificationService._();
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  final AuthStorage _storage = AuthStorage();
  Future<void>? _initialization;
  Future<void> _scheduleQueue = Future<void>.value();
  static const _channel = 'attendance_schedule';

  Future<void> initialize() async {
    if (_initialization != null) return _initialization!;
    _initialization = _initializePlugin();
    return _initialization!;
  }

  Future<void> _initializePlugin() async {
    tz_data.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Makassar'));
    const settings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: settings));
  }

  Future<bool> requestPermission() async {
    await initialize();
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await android?.requestNotificationsPermission() ?? false;
  }

  Future<void> setEnabled(bool enabled) async {
    await initialize();
    await _storage.saveAttendanceNotificationsEnabled(enabled);
    if (!enabled) await cancelAll();
  }

  Future<bool> isEnabled() => _storage.readAttendanceNotificationsEnabled();

  Future<void> scheduleOpeningNotifications({required AttendanceScheduleResponse response, required bool isWorkingDay}) async {
    final operation = _scheduleQueue.then((_) => _scheduleOpeningNotifications(response: response, isWorkingDay: isWorkingDay));
    _scheduleQueue = operation.catchError((error, stackTrace) {
      debugPrint('[notifications] scheduling failed: $error');
    });
    await operation;
  }

  Future<void> _scheduleOpeningNotifications({required AttendanceScheduleResponse response, required bool isWorkingDay}) async {
    await initialize();
    await _cancelAttendanceNotifications();
    if (!await isEnabled() || !isWorkingDay) return;
    var scheduledCount = 0;
    for (var index = 0; index < response.schedules.length; index++) {
      final item = response.schedules[index];
      final seconds = item.secondsUntilChange;
      if (item.available || seconds == null || seconds <= 0) continue;
      final when = DateTime.now().add(Duration(seconds: seconds));
      debugPrint('[notifications] scheduling ${item.type} at $when, seconds=$seconds, timezone=${tz.local.name}');
      await _plugin.zonedSchedule(
        index + 1,
        'Jam absensi telah dibuka',
        '${item.label} sudah dapat dilakukan.',
        _toTzDateTime(when),
        const NotificationDetails(
          android: AndroidNotificationDetails(_channel, 'Jadwal Absensi', channelDescription: 'Notifikasi saat jam absensi dibuka', importance: Importance.high, priority: Priority.high),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
      scheduledCount++;
    }
    final pending = await _plugin.pendingNotificationRequests();
    debugPrint('[notifications] scheduled=$scheduledCount pending=${pending.length} ids=${pending.map((item) => item.id).join(',')}');
  }

  Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }

  Future<void> _cancelAttendanceNotifications() async {
    for (var id = 1; id <= 4; id++) {
      await _plugin.cancel(id);
    }
    debugPrint('[notifications] cancelled attendance ids=1,2,3,4');
  }

  tz.TZDateTime _toTzDateTime(DateTime value) => tz.TZDateTime.local(value.year, value.month, value.day, value.hour, value.minute, value.second);
}
