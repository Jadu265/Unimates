import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'config/routes.dart';
import 'config/theme_provider.dart';
import 'services/simple_notif.dart';
import 'services/reminder_manager.dart';
import 'services/notification_permission.dart';
import 'services/feature_flags.dart';

// Global theme notifiers (deprecated, using ThemeProvider instead)
final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.system);
final ValueNotifier<Color> colorNotifier =
    ValueNotifier(const Color(0xFF7927F5));

Future<void> main() async {
  try {
    WidgetsFlutterBinding.ensureInitialized();

    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    // Enable persistence for offline support
    try {
      FirebaseDatabase.instance.setPersistenceEnabled(true);
    } catch (e) {
      print('Could not enable persistence: $e');
      // Continue anyway, persistence is optional
    }

    // Initialize timezone with Asia/Dhaka
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
    print('🌍 Timezone configured: Asia/Dhaka');
    // Request runtime notification permission (Android 13+ / iOS)
    try {
      final granted = await NotificationPermission.checkAndRequest();
      print('🔐 Notification permission granted: $granted');
    } catch (e) {
      print('⚠️ Permission request failed: $e');
    }

    // Initialize simple notification service
    await SimpleNotif.init();
    SimpleNotif.startCheck();

    // Load feature flags (e.g., Claude Haiku enablement)
    await FeatureFlags.init();

    // Reschedule reminders on app start if user is logged in
    if (FirebaseAuth.instance.currentUser != null) {
      await _ensureNotificationSettingsExist();
      try {
        await ReminderManager()
            .rescheduleAllReminders()
            .timeout(const Duration(seconds: 5));
      } catch (e) {
        print('⚠️ Main: Failed to reschedule reminders: $e');
        // Continue anyway, reminders will be rescheduled on dashboard
      }
    }

    runApp(const MyApp());
  } catch (e) {
    print('Initialization error: $e');
    runApp(const ErrorApp());
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            title: 'Unimates',
            theme: themeProvider.getLightTheme(),
            darkTheme: themeProvider.getDarkTheme(),
            themeMode: themeProvider.themeMode,
            routes: Routes.getRoutes(),
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

class ErrorApp extends StatelessWidget {
  const ErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('App initialization failed. Please check your setup.'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  runApp(const MyApp());
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Ensure notification settings exist in Firebase, create defaults if needed
Future<void> _ensureNotificationSettingsExist() async {
  try {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final settingsRef = FirebaseDatabase.instance
        .ref()
        .child('users')
        .child(user.uid)
        .child('notificationSettings');

    final snapshot = await settingsRef.get();

    if (!snapshot.exists) {
      print('📱 [Init] Creating default notification settings');
      // Create default settings if they don't exist
      await settingsRef.set({
        'vibrationEnabled': true,
        'alarmEnabled': true,
        'selectedAlarmSound': 'alarm_default',
        'classReminders': true,
        'classReminderHours': 0,
        'classReminderMinutes': 15,
        'assignmentReminders': true,
        'assignmentReminderDays': 1,
        'assignmentReminderHours': 0,
        'examReminders': true,
        'examReminderDays': 1,
        'examReminderHours': 0,
        'studyTimerReminders': true,
      });
      print('📱 [Init] Default notification settings created');
    }
  } catch (e) {
    print('📱 [Init] Error ensuring notification settings: $e');
  }
}
