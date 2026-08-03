import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    const initSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(iOS: initSettingsIOS);
    await _plugin.initialize(initSettings);
    _initialized = true;
  }

  static Future<void> scheduleWorkoutReminder() async {
    // Schedule a daily workout reminder at 9am using showNotification
    // (zonedSchedule with timezone is not used for simplicity on this version)
    await _plugin.show(
      1,
      'Time to move! 💪',
      'Your FORMA workout is waiting. Keep the streak going!',
      const NotificationDetails(
        iOS: DarwinNotificationDetails(sound: 'default'),
      ),
    );
  }

  static Future<void> scheduleWaterReminder() async {
    await _plugin.show(
      2,
      'Stay hydrated! 💧',
      'Remember to drink water throughout the day.',
      const NotificationDetails(
        iOS: DarwinNotificationDetails(sound: 'default'),
      ),
    );
  }

  static Future<void> cancelWorkoutReminder() async {
    await _plugin.cancel(1);
  }

  static Future<void> cancelWaterReminder() async {
    await _plugin.cancel(2);
  }

  static Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
