import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/theme_provider.dart';
import '../services/feature_flags.dart';
import '../services/simple_notif.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
      ),
      body: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8.0),
            children: [
              // General Section
              _buildSectionHeader(context, 'General'),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Edit Profile'),
                subtitle:
                    const Text('Change your name, photo, and other details'),
                onTap: () {
                  Navigator.pushNamed(context, '/profile');
                },
              ),
              const Divider(),

              // Appearance Section
              _buildSectionHeader(context, 'Appearance'),
              ListTile(
                leading: const Icon(Icons.brightness_6_outlined),
                title: const Text('Theme Mode'),
                subtitle: Text(themeProvider.themeMode.name.capitalize()),
                onTap: () => _showThemeDialog(context, themeProvider),
              ),
              const Divider(),

              // Notifications Section
              _buildSectionHeader(context, 'Notifications'),
              ListTile(
                leading: const Icon(Icons.notifications_outlined),
                title: const Text('Notification Settings'),
                subtitle: const Text('Configure reminders and alerts'),
                onTap: () {
                  Navigator.pushNamed(context, '/notification-settings');
                },
              ),
              // Quick test: send a test notification from Settings
              ListTile(
                leading: const Icon(Icons.bug_report_outlined),
                title: const Text('Send test notification'),
                subtitle: const Text('Trigger a local notification now'),
                onTap: () async {
                  try {
                    await SimpleNotif.showNow(
                        999999, 'Test Notification', 'This is a test', 'test_channel');
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Test notification sent')),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Send failed: $e')),
                      );
                    }
                  }
                },
              ),
              if (FeatureFlags.claudeHaikuEnabledGlobal)
                FutureBuilder<bool>(
                  future: FeatureFlags.isUserClaudeEnabled(),
                  builder: (context, snap) {
                    final enabled = snap.data == true;
                    return SwitchListTile(
                      title: const Text('Enable AI Assistant'),
                      subtitle: const Text('Claude Haiku study & summary help'),
                      value: enabled,
                      onChanged: (v) async {
                        await FeatureFlags.setUserClaudeEnabled(v);
                        setState(() {});
                      },
                    );
                  },
                ),
              const Divider(),

              // About Section
              _buildSectionHeader(context, 'About'),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('About Unimates'),
                onTap: () => _showDetailedAboutDialog(context),
              ),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.redAccent),
                title: const Text('Logout',
                    style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.of(context).pushNamedAndRemoveUntil(
                        '/login', (Route<dynamic> route) => false);
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }

  Padding _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  void _showThemeDialog(BuildContext context, ThemeProvider themeProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Theme'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RadioListTile<ThemeMode>(
              title: const Text('System Default'),
              value: ThemeMode.system,
              groupValue: themeProvider.themeMode,
              onChanged: (value) {
                themeProvider.setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Light'),
              value: ThemeMode.light,
              groupValue: themeProvider.themeMode,
              onChanged: (value) {
                themeProvider.setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
            RadioListTile<ThemeMode>(
              title: const Text('Dark'),
              value: ThemeMode.dark,
              groupValue: themeProvider.themeMode,
              onChanged: (value) {
                themeProvider.setThemeMode(value!);
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailedAboutDialog(BuildContext context) {
    final theme = Theme.of(context);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('About Unimates'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // App Description
              Text(
                'Your Academic Companion',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Manage your academic life with ease - organize exams, assignments, notes, and schedules all in one place.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              // Version Info
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Version 1.0.0',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Features Section
              Text(
                'Features',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),

              // Feature List
              _buildFeatureItem(
                icon: Icons.quiz_outlined,
                title: 'Exam Management',
                description: 'Track and manage all your exams in one place',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.assignment_outlined,
                title: 'Assignments',
                description: 'Never miss a deadline with assignment tracking',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.note_outlined,
                title: 'Digital Notes',
                description: 'Take and organize notes with color coding',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.schedule_outlined,
                title: 'Class Routine',
                description: 'View your weekly class schedule at a glance',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.grade_outlined,
                title: 'Grade Tracker',
                description: 'Monitor your academic performance',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.notifications_active_outlined,
                title: 'Smart Notifications',
                description: 'Get timely reminders for exams and deadlines',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.book_outlined,
                title: 'Study Sessions',
                description: 'Track and optimize your study time',
                theme: theme,
              ),
              _buildFeatureItem(
                icon: Icons.palette_outlined,
                title: 'Dark Mode',
                description: 'Easy on the eyes with customizable themes',
                theme: theme,
              ),

              const SizedBox(height: 16),

              // Copyright
              Center(
                child: Text(
                  '© 2024 Unimates\nYour Academic Partner',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureItem({
    required IconData icon,
    required String title,
    required String description,
    required ThemeData theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              size: 20,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

extension on String {
  String capitalize() {
    if (isEmpty) return "";
    return "${this[0].toUpperCase()}${substring(1)}";
  }
}
