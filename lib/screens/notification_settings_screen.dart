import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/reminder_manager.dart';
import '../services/simple_notif.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends State<NotificationSettingsScreen> {
  final _user = FirebaseAuth.instance.currentUser;
  late final DatabaseReference _settingsRef;

  bool _vibrationEnabled = true;
  bool _alarmEnabled = true;
  String _selectedSound = 'alarm_default';
  bool _classReminders = true;
  int _classReminderHours = 0;
  int _classReminderMinutes = 15;
  bool _assignmentReminders = true;
  int _assignmentReminderDays = 1;
  int _assignmentReminderHours = 0;
  bool _examReminders = true;
  int _examReminderDays = 1;
  int _examReminderHours = 0;
  bool _studyTimerReminders = true;

  @override
  void initState() {
    super.initState();
    if (_user != null) {
      _settingsRef = FirebaseDatabase.instance
          .ref()
          .child('users')
          .child(_user.uid)
          .child('notificationSettings');
      _loadSettings();
    }
  }

  Future<void> _loadSettings() async {
    try {
      final snapshot = await _settingsRef.get();
      if (snapshot.exists) {
        final settings = Map<String, dynamic>.from(snapshot.value as Map);
        setState(() {
          _vibrationEnabled = settings['vibrationEnabled'] ?? true;
          _alarmEnabled = settings['alarmEnabled'] ?? true;
          _selectedSound = settings['selectedAlarmSound'] ?? 'alarm_default';
          _classReminders = settings['classReminders'] ?? true;
          _classReminderHours = settings['classReminderHours'] ?? 0;
          _classReminderMinutes = settings['classReminderMinutes'] ?? 15;
          _assignmentReminders = settings['assignmentReminders'] ?? true;
          _assignmentReminderDays = settings['assignmentReminderDays'] ?? 1;
          _assignmentReminderHours = settings['assignmentReminderHours'] ?? 0;
          _examReminders = settings['examReminders'] ?? true;
          _examReminderDays = settings['examReminderDays'] ?? 1;
          _examReminderHours = settings['examReminderHours'] ?? 0;
          _studyTimerReminders = settings['studyTimerReminders'] ?? true;
        });
      }
    } catch (e) {
      print('Error loading settings: $e');
    }
  }

  Future<void> _saveSettings() async {
    try {
      // FIRST - Show immediate test notification
      await SimpleNotif.showNow(
        999999,
        '🔔 Testing Notification',
        'If you see this, notification is working!',
        'test_channel',
      );

      print('💾 Saving settings...');
      print('💾 Class: $_classReminders ($_classReminderMinutes min)');

      await _settingsRef.set({
        'vibrationEnabled': _vibrationEnabled,
        'alarmEnabled': _alarmEnabled,
        'selectedAlarmSound': _selectedSound,
        'classReminders': _classReminders,
        'classReminderHours': _classReminderHours,
        'classReminderMinutes': _classReminderMinutes,
        'assignmentReminders': _assignmentReminders,
        'assignmentReminderDays': _assignmentReminderDays,
        'assignmentReminderHours': _assignmentReminderHours,
        'examReminders': _examReminders,
        'examReminderDays': _examReminderDays,
        'examReminderHours': _examReminderHours,
        'studyTimerReminders': _studyTimerReminders,
      });

      print('💾 Settings saved to Firebase');

      await SimpleNotif.clear();
      print('💾 Cleared old notifications');

      print('🔔 Rescheduling reminders...');
      await ReminderManager().rescheduleAllReminders();
      print('🔔 Done rescheduling');

      final prefs = await SharedPreferences.getInstance();
      final count = prefs.getStringList('notif_list')?.length ?? 0;
      print('✅ Total scheduled: $count');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Settings saved! Check notification popup')),
        );
      }
    } catch (e) {
      print('❌ Error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notification Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader('General'),
          SwitchListTile(
            title: const Text('Vibration'),
            value: _vibrationEnabled,
            onChanged: (v) => setState(() => _vibrationEnabled = v),
          ),
          SwitchListTile(
            title: const Text('Alarm Sound'),
            value: _alarmEnabled,
            onChanged: (v) => setState(() => _alarmEnabled = v),
          ),
          const Divider(),

          // Class Reminders Section
          _buildSectionHeader('📚 Class Reminders'),
          SwitchListTile(
            title: const Text('Enable Class Reminders'),
            subtitle: const Text('Get notified before classes start'),
            value: _classReminders,
            onChanged: (v) => setState(() => _classReminders = v),
          ),
          if (_classReminders) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Text('Remind me: '),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: _classReminderMinutes,
                        items: [2, 5, 10, 15, 30, 60].map((min) {
                          return DropdownMenuItem(
                            value: min,
                            child: Text(min >= 60
                                ? '${min ~/ 60} hour'
                                : '$min minutes before'),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _classReminderMinutes = v!),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const Divider(),

          // Assignment Reminders Section
          _buildSectionHeader('📝 Assignment Reminders'),
          SwitchListTile(
            title: const Text('Enable Assignment Reminders'),
            subtitle: const Text('Get notified before assignment deadlines'),
            value: _assignmentReminders,
            onChanged: (v) => setState(() => _assignmentReminders = v),
          ),
          if (_assignmentReminders) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Days: '),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: _assignmentReminderDays,
                        items: [0, 1, 2, 3, 5, 7].map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text(day == 0
                                ? 'Same day'
                                : '$day ${day == 1 ? 'day' : 'days'}'),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _assignmentReminderDays = v!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Hours: '),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: _assignmentReminderHours,
                        items: [0, 1, 2, 3, 6, 12].map((hour) {
                          return DropdownMenuItem(
                            value: hour,
                            child: Text(hour == 0
                                ? '0 hours'
                                : '$hour ${hour == 1 ? 'hour' : 'hours'}'),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _assignmentReminderHours = v!),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const Divider(),

          // Exam Reminders Section
          _buildSectionHeader('📋 Exam Reminders'),
          SwitchListTile(
            title: const Text('Enable Exam Reminders'),
            subtitle: const Text('Get notified before exams'),
            value: _examReminders,
            onChanged: (v) => setState(() => _examReminders = v),
          ),
          if (_examReminders) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text('Days: '),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: _examReminderDays,
                        items: [0, 1, 2, 3, 5, 7].map((day) {
                          return DropdownMenuItem(
                            value: day,
                            child: Text(day == 0
                                ? 'Same day'
                                : '$day ${day == 1 ? 'day' : 'days'}'),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _examReminderDays = v!),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Text('Hours: '),
                      const SizedBox(width: 10),
                      DropdownButton<int>(
                        value: _examReminderHours,
                        items: [0, 1, 2, 3, 6, 12].map((hour) {
                          return DropdownMenuItem(
                            value: hour,
                            child: Text(hour == 0
                                ? '0 hours'
                                : '$hour ${hour == 1 ? 'hour' : 'hours'}'),
                          );
                        }).toList(),
                        onChanged: (v) =>
                            setState(() => _examReminderHours = v!),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const Divider(),

          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Save Notification Settings',
                    style: TextStyle(fontSize: 16)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
