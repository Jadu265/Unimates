import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:convert';
import 'package:timezone/timezone.dart' as tz;
import 'notification_permission.dart';

class SimpleNotif {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static Timer? _checkTimer;
  static bool _permissionGranted = false;

  static Future<void> init() async {
    // Initialize with proper settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings =
        InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _plugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        print(' Notification tapped: ${details.payload}');
      },
    );

    // Request permission explicitly for Android 13+
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      // Request notification permission
      final bool? granted = await androidPlugin.requestNotificationsPermission();
      _permissionGranted = granted ?? false;
      print(' Notification permission granted: ${_permissionGranted}');

      // Request exact alarm permission for Android 12+ (critical for scheduled notifications)
      final bool? exactAlarmPermission =
          await androidPlugin.requestExactAlarmsPermission();
      print(
          ' Exact alarm permission granted: ${exactAlarmPermission ?? false}');

      // Create notification channels with maximum visibility settings
      final channels = [
        AndroidNotificationChannel(
          'class_reminders',
          'Class Reminders',
          description: 'Notifications for upcoming classes',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'assignment_reminders',
          'Assignment Reminders',
          description: 'Notifications for assignment deadlines',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'exam_reminders',
          'Exam Reminders',
          description: 'Notifications for upcoming exams',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
        AndroidNotificationChannel(
          'test_channel',
          'Test Notifications',
          description: 'Test notifications to verify system works',
          importance: Importance.max,
          enableVibration: true,
          playSound: true,
          showBadge: true,
        ),
      ];

      for (final channel in channels) {
        await androidPlugin.createNotificationChannel(channel);
        print(' Created channel: ${channel.name}');
      }
    }

    print(' SimpleNotif initialized successfully');
  }

  static void startCheck() {
    _checkTimer?.cancel();
    _check();
    // Check every 5 seconds for maximum reliability (for immediate notifications)
    _checkTimer = Timer.periodic(Duration(seconds: 5), (_) => _check());
    print(' SimpleNotif check timer started (5s interval)');
  }

  static Future<void> _check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('notif_list') ?? [];
      final now = DateTime.now();

      print(
          ' [CHECK] ${now.toString().substring(11, 19)} | Scheduled: ${list.length}');

      bool anyUpdated = false;
      for (int i = 0; i < list.length; i++) {
        final item = jsonDecode(list[i]) as Map;
        final time = DateTime.parse(item['time']);
        final shown = item['shown'] == true;
        final isTimeCome = time
            .isBefore(now.add(Duration(seconds: 30))); // Show if within 30 sec

        if (!shown && isTimeCome) {
          print(' [SHOW] ${item['title']} at $time');
          try {
            await _plugin.show(
              item['id'],
              item['title'],
              item['body'],
              NotificationDetails(
                android: AndroidNotificationDetails(
                  item['channel'],
                  item['channel'],
                  importance: Importance.max,
                  priority: Priority.max,
                  enableVibration: true,
                  playSound: true,
                ),
              ),
            );
            item['shown'] = true;
            list[i] = jsonEncode(item);
            anyUpdated = true;
            print(' [SHOWED] ${item['title']}');
          } catch (showError) {
            print(' [Show Error] ${item['title']}: $showError');
          }
        }
      }

      if (anyUpdated) {
        await prefs.setStringList('notif_list', list);
      }
    } catch (e) {
      print(' [CHECK Error] $e');
      try {
        throw e;
      } catch (st) {
        print(' [CHECK Stack] $st');
      }
    }
  }

  static Future<void> add(
    int id,
    String title,
    String body,
    DateTime time,
    String channel,
  ) async {
    try {
      // Store locally for polling timer (backup method)
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('notif_list') ?? [];
      list.add(
        jsonEncode({
          'id': id,
          'title': title,
          'body': body,
          'time': time.toIso8601String(),
          'channel': channel,
          'shown': false,
        }),
      );
      await prefs.setStringList('notif_list', list);
      print(' [Add] Stored for polling: $title at $time');

      // ALSO schedule using native Android scheduler (PRIMARY METHOD - works in background!)
      try {
        final tzTime = tz.TZDateTime.from(time, tz.local);

        // Use the exact same pattern as the working example
        await _plugin.zonedSchedule(
          id,
          title,
          body,
          tzTime,
          NotificationDetails(
            android: AndroidNotificationDetails(
              channel,
              channel,
              channelDescription: 'Reminder notification',
              importance: Importance.max,
              priority: Priority.high,
              enableVibration: true,
              playSound: true,
              ticker: 'reminder',
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
        print(' [Add] Native scheduled: $title at $time');
      } catch (scheduleError) {
        print(
            ' [Add] Native schedule failed (attempting immediate show): $scheduleError');
        try {
          // Fallback: attempt to show immediately so user still sees reminder
          await _plugin.show(
            id,
            title,
            body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                channel,
                channel,
                channelDescription: 'Reminder fallback',
                importance: Importance.max,
                priority: Priority.high,
                enableVibration: true,
                playSound: true,
              ),
            ),
          );
          print(' [Fallback Show] $title');
        } catch (fallbackError) {
          print(' [Fallback Show Error] $fallbackError');
        }
      }
    } catch (e) {
      print(' [Add] Error: $e');
      try {
        throw e;
      } catch (st) {
        print(' [Add Stack] $st');
      }
    }
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notif_list');
    await _plugin.cancelAll(); // Cancel all scheduled notifications
    print(' [Clear] Cleared all scheduled and stored notifications');
  }

  /// Show a notification immediately (useful for testing)
  static Future<void> showNow(
      int id, String title, String body, String channel) async {
    try {
      // Ensure permission is granted; try to request if not
      if (!_permissionGranted) {
        try {
          final ok = await NotificationPermission.checkAndRequest();
          _permissionGranted = ok;
          print(' Permission rechecked before showNow: $_permissionGranted');
        } catch (permErr) {
          print(' Permission recheck failed: $permErr');
        }
        if (!_permissionGranted) {
          print(' Notifications not permitted. Consider enabling in app settings.');
          // Attempt to open app settings so user can enable notifications
          try {
            await NotificationPermission.launchAppSettings();
          } catch (openErr) {
            print(' Could not open app settings: $openErr');
          }
        }
      }
      await _plugin.show(
        id,
        title,
        body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channel,
            channel,
            channelDescription: 'Test notification',
            importance: Importance.max,
            priority: Priority.high,
            enableVibration: true,
            playSound: true,
            ticker: 'test',
          ),
        ),
      );
      print(' [SimpleNotif] showNow: $title');
    } catch (e) {
      print(' [SimpleNotif] showNow error: $e');
      try {
        throw e;
      } catch (st) {
        print(' [showNow Stack] $st');
      }
    }
  }
}
