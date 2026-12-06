import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_local_timezone/flutter_local_timezone.dart';
import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  Future<void> initialize() async {
    timezone_data.initializeTimeZones();
    tz.setLocalLocation(
      tz.getLocation(LocalTimezone.getTimeZoneName()),
    );

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(settings: initializationSettings);

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();

    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    await ios?.requestPermissions(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  Future<void> scheduleReminder({
    required int id,
    required String taskTitle,
    required DateTime reminderAt,
  }) async {
    if (!reminderAt.isAfter(DateTime.now())) return;

    final scheduledDate = tz.TZDateTime.from(reminderAt, tz.local);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'planly_task_reminders',
        'Task reminders',
        channelDescription: 'Notifications for your scheduled Planly tasks',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: id,
      title: 'Planly reminder',
      body: taskTitle,
      scheduledDate: scheduledDate,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: id.toString(),
    );
  }

  Future<void> cancelReminder(int id) => _plugin.cancel(id: id);
}
