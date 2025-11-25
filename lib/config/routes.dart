import 'package:flutter/material.dart';
import '../screens/login_screen.dart';
import '../screens/signup_screen.dart';
import '../screens/dashboard_screen.dart';
import '../screens/routine_screen.dart';
import '../screens/cgpa_screen.dart';
import '../screens/notes_screen.dart';
import '../screens/profile_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/study_timer_screen.dart';
import '../screens/assignments_screen.dart';
import '../screens/theme_settings_screen.dart';
import '../screens/about_screen.dart';
import '../screens/exam_screen.dart';
import '../screens/attendance_screen.dart';
import '../screens/notification_settings_screen.dart';

class Routes {
  static const String login = '/login';
  static const String signup = '/signup';
  static const String dashboard = '/dashboard';
  static const String routine = '/routine';
  static const String cgpa = '/cgpa';
  static const String notes = '/notes';
  static const String profile = '/profile';
  static const String settings = '/settings';
  static const String studyTimer = '/study-timer';
  static const String assignments = '/assignments';
  static const String themeSettings = '/theme-settings';
  static const String about = '/about';
  static const String exams = '/exams';
  static const String attendance = '/attendance';
  static const String notificationSettings = '/notification-settings';

  static Map<String, WidgetBuilder> getRoutes() {
    return {
      login: (context) => const LoginScreen(),
      signup: (context) => const SignUpScreen(),
      dashboard: (context) => const DashboardScreen(),
      routine: (context) => const RoutineScreen(),
      cgpa: (context) => const CGPAScreen(),
      notes: (context) => const NotesScreen(),
      profile: (context) => const ProfileScreen(),
      settings: (context) => const SettingsScreen(),
      studyTimer: (context) => const StudyTimerScreen(),
      assignments: (context) => const AssignmentsScreen(),
      themeSettings: (context) => const ThemeSettingsScreen(),
      about: (context) => const AboutScreen(),
      exams: (context) => const ExamScreen(),
      attendance: (context) => const AttendanceScreen(),
      notificationSettings: (context) => const NotificationSettingsScreen(),
    };
  }
}
