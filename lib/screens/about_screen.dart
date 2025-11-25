import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // App Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: const DecorationImage(
                  image: AssetImage('assets/icon/icon.png'),
                  fit: BoxFit.cover,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // App Name and Tagline
            Text(
              'Unimates',
              style: theme.textTheme.headlineLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your Academic Companion',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // App Description
            Text(
              'Manage your academic life with ease - organize exams, assignments, notes, and schedules all in one place.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),

            // Version Info
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Version 1.0.0',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Features Section
            Text(
              'Features',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),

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

            const SizedBox(height: 32),

            // Copyright
            Text(
              '© 2024 Unimates\nYour Academic Partner',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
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
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              size: 24,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
