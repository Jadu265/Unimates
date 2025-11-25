import 'package:workmanager/workmanager.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      print('🔔 [Background] Task started: $task');
      await _checkAndShowNotifications();
      return true;
    } catch (e) {
      print('❌ [Background] Error: $e');
      return false;
    }
  });
}

Future<void> _checkAndShowNotifications() async {
  final prefs = await SharedPreferences.getInstance();
  final list = prefs.getStringList('notif_list') ?? [];

  if (list.isEmpty) {
    print('📭 [Background] No notifications scheduled');
    return;
  }

  final now = DateTime.now();
  bool anyUpdated = false;

  final plugin = FlutterLocalNotificationsPlugin();

  // Initialize plugin for background
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  await plugin.initialize(const InitializationSettings(android: android));

  for (int i = 0; i < list.length; i++) {
    try {
      final item = jsonDecode(list[i]) as Map;
      final time = DateTime.parse(item['time']);
      final shown = item['shown'] == true;
      final isTimeCome = time.isBefore(now.add(Duration(minutes: 1)));

      if (!shown && isTimeCome) {
        print('🔔 [Background] Showing: ${item['title']}');

        await plugin.show(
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
      }
    } catch (e) {
      print('❌ [Background] Error processing item: $e');
    }
  }

  if (anyUpdated) {
    await prefs.setStringList('notif_list', list);
  }
}

class BackgroundNotificationService {
  static Future<void> initialize() async {
    await Workmanager().initialize(
      callbackDispatcher,
      isInDebugMode: false,
    );

    // Schedule periodic check every 15 minutes
    await Workmanager().registerPeriodicTask(
      'notification_check',
      'checkNotifications',
      frequency: const Duration(minutes: 15),
      constraints: Constraints(
        networkType: NetworkType.not_required,
      ),
    );

    print('✅ [BackgroundService] Initialized');
  }

  static Future<void> scheduleImmediateCheck() async {
    await Workmanager().registerOneOffTask(
      'immediate_check_${DateTime.now().millisecondsSinceEpoch}',
      'checkNotifications',
      initialDelay: const Duration(seconds: 5),
    );
    print('✅ [BackgroundService] Immediate check scheduled');
  }
}
