import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'simple_notif.dart';

/// Manages scheduling and rescheduling of all reminders based on user settings
class ReminderManager {
  static final ReminderManager _instance = ReminderManager._internal();

  factory ReminderManager() {
    return _instance;
  }

  ReminderManager._internal();

  /// Reschedule all reminders when app starts or settings are updated
  Future<void> rescheduleAllReminders() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        print('❌ [Reminder] No user logged in');
        return;
      }

      print('✅ [Reminder] === RESCHEDULING ALL REMINDERS ===');

      // Cancel existing notifications - IMPORTANT: Clear old ones first
      await SimpleNotif.clear();
      print('✅ [Reminder] Cleared old notifications');

      // Get notification settings
      final settingsSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(user.uid)
          .child('notificationSettings')
          .get();

      if (!settingsSnapshot.exists) {
        print('❌ [Reminder] No notification settings found');
        return;
      }

      final settings = Map<String, dynamic>.from(settingsSnapshot.value as Map);

      // Schedule class reminders
      if (settings['classReminders'] == true) {
        print('✅ [Reminder] Scheduling class reminders...');
        await _scheduleClassReminders(user.uid, settings);
      }

      // Schedule assignment reminders
      if (settings['assignmentReminders'] == true) {
        print('✅ [Reminder] Scheduling assignment reminders...');
        await _scheduleAssignmentReminders(user.uid, settings);
      }

      // Schedule exam reminders
      if (settings['examReminders'] == true) {
        print('✅ [Reminder] Scheduling exam reminders...');
        await _scheduleExamReminders(user.uid, settings);
      }

      print('✅ [Reminder] === ALL REMINDERS SCHEDULED ===');
    } catch (e) {
      print('❌ [Reminder] Error rescheduling reminders: $e');
    }
  }

  /// Schedule reminders for all classes based on routine
  Future<void> _scheduleClassReminders(
    String userId,
    Map<String, dynamic> settings,
  ) async {
    try {
      print('📚 [ClassReminder] Starting to schedule class reminders');
      final routinesSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('routines')
          .child(userId)
          .get();

      if (!routinesSnapshot.exists) {
        print('📚 [ClassReminder] No routines found');
        return;
      }

      final routinesMap =
          Map<String, dynamic>.from(routinesSnapshot.value as Map);

      final reminderHours = settings['classReminderHours'] ?? 0;
      final reminderMinutes = settings['classReminderMinutes'] ?? 15;
      print(
          '📚 [ClassReminder] Reminder settings: $reminderHours hours, $reminderMinutes minutes');

      int id = 1000;
      int scheduledCount = 0;

      for (final entry in routinesMap.entries) {
        final routine = Map<String, dynamic>.from(entry.value as Map);
        final subjectName = routine['subjectName'] ?? 'Class';
        final day = routine['day'] ?? '';
        final startTime = routine['startTime'] ?? '';
        final room = routine['room'] ?? '';
        final building = routine['building'] ?? '';

        print(
            '📚 [ClassReminder] Processing: $subjectName on $day at $startTime');

        final classDateTime = _getNextClassDateTime(day, startTime);
        if (classDateTime != null) {
          final reminderDateTime = classDateTime.subtract(
            Duration(hours: reminderHours, minutes: reminderMinutes),
          );

          print(
              '📚 [ClassReminder] Class time: $classDateTime, Reminder time: $reminderDateTime');

          // Only schedule if reminder time is in the future
          if (reminderDateTime.isAfter(DateTime.now())) {
            print(
                '📚 [ClassReminder] ✅ Scheduling notification for $subjectName');
            await SimpleNotif.add(
              id++,
              '$subjectName Class Reminder',
              'Your class starts in ${reminderHours > 0 ? '$reminderHours hour(s)' : ''}${reminderMinutes > 0 ? ' $reminderMinutes minute(s)' : ''} at $room, $building',
              reminderDateTime,
              'class_reminders',
            );
            scheduledCount++;
          } else {
            print(
                '📚 [ClassReminder] ❌ Reminder time is in the past, skipping');
          }
        } else {
          print('📚 [ClassReminder] ❌ Could not parse class time');
        }
      }
      print(
          '📚 [ClassReminder] Total class reminders scheduled: $scheduledCount');
    } catch (e) {
      print('📚 [ClassReminder] ❌ Error scheduling class reminders: $e');
    }
  }

  /// Schedule reminders for all assignments
  Future<void> _scheduleAssignmentReminders(
    String userId,
    Map<String, dynamic> settings,
  ) async {
    try {
      final assignmentsSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(userId)
          .child('assignments')
          .get();

      if (!assignmentsSnapshot.exists) return;

      final assignmentsMap =
          Map<String, dynamic>.from(assignmentsSnapshot.value as Map);

      final reminderDays = settings['assignmentReminderDays'] ?? 1;
      final reminderHours = settings['assignmentReminderHours'] ?? 0;

      int id = 2000;
      for (final entry in assignmentsMap.entries) {
        final assignment = Map<String, dynamic>.from(entry.value as Map);
        final title = assignment['title'] ?? 'Assignment';
        final dueDate = assignment['dueDate'] as String?;

        if (dueDate != null && dueDate.isNotEmpty) {
          try {
            final dueDatetime = DateTime.parse(dueDate);
            final reminderDateTime = dueDatetime.subtract(
              Duration(days: reminderDays, hours: reminderHours),
            );

            // Only schedule if reminder time is in the future
            if (reminderDateTime.isAfter(DateTime.now())) {
              await SimpleNotif.add(
                id++,
                'Assignment Reminder',
                '$title is due in ${reminderDays} day(s)',
                reminderDateTime,
                'assignment_reminders',
              );
            }
          } catch (e) {
            print('Error parsing assignment due date: $e');
          }
        }
      }
    } catch (e) {
      print('Error scheduling assignment reminders: $e');
    }
  }

  /// Schedule reminders for all exams
  Future<void> _scheduleExamReminders(
    String userId,
    Map<String, dynamic> settings,
  ) async {
    try {
      final examsSnapshot = await FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(userId)
          .child('exams')
          .get();

      if (!examsSnapshot.exists) return;

      final examsMap = Map<String, dynamic>.from(examsSnapshot.value as Map);

      final reminderDays = settings['examReminderDays'] ?? 1;
      final reminderHours = settings['examReminderHours'] ?? 0;

      int id = 3000;
      for (final entry in examsMap.entries) {
        final exam = Map<String, dynamic>.from(entry.value as Map);
        final subjectName = exam['subjectName'] ?? 'Exam';
        final type = exam['type'] ?? 'Exam';
        final date = exam['date'] as String?;
        final time = exam['time'] as String?;

        if (date != null &&
            date.isNotEmpty &&
            time != null &&
            time.isNotEmpty) {
          try {
            // Parse date and time
            final timeParts = time.split(':');
            final hour = int.tryParse(timeParts[0]) ?? 9;
            final minute = int.tryParse(timeParts[1]) ?? 0;

            final examDateTime = DateTime.parse(date).copyWith(
              hour: hour,
              minute: minute,
            );

            final reminderDateTime = examDateTime.subtract(
              Duration(days: reminderDays, hours: reminderHours),
            );

            // Only schedule if reminder time is in the future
            if (reminderDateTime.isAfter(DateTime.now())) {
              await SimpleNotif.add(
                id++,
                'Exam Reminder',
                '$subjectName $type exam in ${reminderDays} day(s)',
                reminderDateTime,
                'exam_reminders',
              );
            }
          } catch (e) {
            print('Error parsing exam date/time: $e');
          }
        }
      }
    } catch (e) {
      print('Error scheduling exam reminders: $e');
    }
  }

  /// Get next occurrence of a class given day and time
  DateTime? _getNextClassDateTime(String dayName, String timeString) {
    try {
      const dayNames = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday'
      ];
      int targetDay =
          dayNames.indexOf(dayName) + 1; // weekday is 1-7 (Mon=1, Sun=7)
      if (targetDay == 0) return null; // Invalid day name

      final timeParts = timeString.split(':');
      if (timeParts.length != 2) return null;
      final hour = int.tryParse(timeParts[0]) ?? 0;
      final minute = int.tryParse(timeParts[1]) ?? 0;

      DateTime now = DateTime.now();
      DateTime nextClass = DateTime(now.year, now.month, now.day, hour, minute);

      // If time has passed today, start from tomorrow
      if (nextClass.isBefore(now)) {
        nextClass = nextClass.add(const Duration(days: 1));
      }

      // Find next occurrence of the target day
      int daysToAdd = (targetDay - nextClass.weekday) % 7;
      if (daysToAdd < 0) daysToAdd += 7;
      if (daysToAdd == 0 && nextClass.isBefore(now)) daysToAdd = 7;

      nextClass = nextClass.add(Duration(days: daysToAdd));

      print(
          '📚 [GetNextClass] Day: $dayName (target=$targetDay), Time: $timeString, Calculated: $nextClass');
      return nextClass;
    } catch (e) {
      print('❌ [GetNextClass] Error: $e');
      return null;
    }
  }
}
