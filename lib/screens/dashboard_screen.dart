import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/user_model.dart';
import '../services/database_service.dart';
import 'cgpa_screen.dart';
import 'routine_screen.dart';
import 'notes_screen.dart';
import 'study_timer_screen.dart';
import 'class_schedule_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _auth = FirebaseAuth.instance;
  final _dbService = DatabaseService();
  User? get user => _auth.currentUser;
  UserModel? _userProfile;
  StreamSubscription<Map<String, dynamic>?>? _profileSubscription;
  late DateTime _currentTime;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _currentTime = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });

    if (user != null) {
      _profileSubscription =
          _dbService.userProfileStream(user!.uid).listen((data) {
        if (mounted && data != null) {
          setState(() {
            _userProfile = UserModel.fromJson(data);
          });
        }
      }, onError: (error) {
        print('Error loading user profile: $error');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error loading profile: $error')),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _profileSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gradientColors = isDark
        ? [
            const Color(0xFF1A1A2E),
            const Color(0xFF16213E),
            const Color(0xFF0F3460),
          ]
        : [
            const Color(0xFF667EEA),
            const Color(0xFF764BA2),
            const Color(0xFFF093FB),
          ];

    return Scaffold(
      drawer: _buildDrawer(context),
      appBar: AppBar(
        elevation: 0,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          'Unimates',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          GestureDetector(
            onTap: () {
              Navigator.of(context).pushNamed('/profile');
            },
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Hero(
                tag: 'profile-avatar',
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.white.withOpacity(0.2),
                  backgroundImage: _userProfile?.photoUrl != null
                      ? NetworkImage(_userProfile!.photoUrl!)
                      : null,
                  child: _userProfile?.photoUrl == null
                      ? Text(
                          _getInitial(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        )
                      : null,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildGreetingCard(context),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Classes',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    StreamBuilder<List<Map<String, dynamic>>>(
                      stream: _dbService.routinesStream(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData || snapshot.data!.isEmpty) {
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withAlpha(26),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.event_busy,
                                        color: theme.colorScheme.primary),
                                  ),
                                  const SizedBox(width: 16),
                                  const Text('No classes scheduled for today'),
                                ],
                              ),
                            ),
                          );
                        }

                        final today = DateTime.now();
                        final routines = snapshot.data!
                            .where((r) => _isRoutineForToday(r, today))
                            .toList()
                          ..sort((a, b) => (a['startTime'] as String)
                              .compareTo(b['startTime'] as String));

                        if (routines.isEmpty) {
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withAlpha(26),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(Icons.event_busy,
                                        color: theme.colorScheme.primary),
                                  ),
                                  const SizedBox(width: 16),
                                  const Text('No classes scheduled for today'),
                                ],
                              ),
                            ),
                          );
                        }

                        return Column(
                          children: routines.map((routine) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color.fromRGBO(0, 0, 0, 0.05),
                                    blurRadius: 10,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(16),
                                leading: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color:
                                        theme.colorScheme.primary.withAlpha(26),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.class_,
                                      color: theme.colorScheme.primary),
                                ),
                                title: Text(
                                  routine['subjectName'] as String,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                subtitle: Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.access_time,
                                        size: 16,
                                        color:
                                            theme.colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        routine['startTime'] as String,
                                        style: TextStyle(
                                          color: theme
                                              .colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        theme.colorScheme.primary.withAlpha(26),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    routine['room'] as String,
                                    style: TextStyle(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
                    ),
                    const SizedBox(height: 24),
                    _buildOverviewCards(),
                    const SizedBox(height: 24),
                    Text(
                      'My Quick Actions',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildQuickActionGrid(),
                  ]),
            ),
          ],
        ),
      ),
    );
  }

  bool _isRoutineForToday(Map<String, dynamic> routine, DateTime today) {
    final dayMap = {
      'Sunday': 7,
      'Monday': 1,
      'Tuesday': 2,
      'Wednesday': 3,
      'Thursday': 4,
      'Friday': 5,
      'Saturday': 6
    };
    final routineDay = routine['day'] as String;
    return dayMap[routineDay] == today.weekday;
  }

  Stream<double> _getProgressStream(String type) {
    switch (type) {
      case 'Assignments':
        return _dbService.assignmentsStream().map((assignments) {
          if (assignments.isEmpty) return 0.0;
          return (assignments.length / 10.0).clamp(0.0, 1.0);
        });
      case 'Notes':
        return _dbService.notesStream().map((notes) {
          if (notes.isEmpty) return 0.0;
          return (notes.length / 10.0).clamp(0.0, 1.0);
        });
      case 'Study Timer':
        return _dbService.studySessionsStream().map((sessions) {
          if (sessions.isEmpty) return 0.0;
          final today = DateTime.now();
          final todaySessions = sessions.where((s) {
            final sessionDate = DateTime.parse(s['date'] as String);
            return sessionDate.year == today.year &&
                sessionDate.month == today.month &&
                sessionDate.day == today.day;
          });
          final totalMinutes = todaySessions.fold<int>(
              0, (sum, session) => sum + (session['duration'] as int));
          return (totalMinutes / (6 * 60)).clamp(0.0, 1.0);
        });
      case 'CGPA':
        return _dbService.gradesStream().map((grades) {
          if (grades.isEmpty) return 0.0;
          double totalPoints = 0;
          double totalCredits = 0;
          for (var grade in grades) {
            totalPoints += (grade['gpa'] as num).toDouble() *
                (grade['credit'] as num).toDouble();
            totalCredits += (grade['credit'] as num).toDouble();
          }
          final cgpa = totalCredits == 0 ? 0 : totalPoints / totalCredits;
          return (cgpa / 4.0).clamp(0.0, 1.0);
        });
      case 'Add Routine':
        return _dbService.routinesStream().map((routines) {
          if (routines.isEmpty) return 0.0;
          return (routines.length / 20.0).clamp(0.0, 1.0);
        });
      case 'Class Schedule':
        return _dbService.routinesStream().map((routines) {
          if (routines.isEmpty) return 0.0;
          final uniqueSemesters = routines.map((r) => r['semester']).toSet();
          return (uniqueSemesters.length / 8.0).clamp(0.0, 1.0);
        });
      case 'Exams':
        return _dbService.examsStream().map((exams) {
          try {
            if (exams.isEmpty) return 0.0;
            return (exams.length / 10.0).clamp(0.0, 1.0);
          } catch (e) {
            print('Error in Exams progress: $e');
            return 0.0;
          }
        });
      case 'Attendance':
        if (user == null) return Stream.value(0.0);
        final ref = FirebaseDatabase.instance.ref('attendance/${user!.uid}');
        return ref.onValue.map((event) {
          if (event.snapshot.value == null) return 0.0;
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          if (data.isEmpty) return 0.0;
          int present = 0;
          data.forEach((key, value) {
            final record = Map<String, dynamic>.from(value as Map);
            if (record['isPresent'] == true) present += 1;
          });
          final ratio = present / data.length;
          return ratio.clamp(0.0, 1.0);
        });
      default:
        return Stream.value(0.0);
    }
  }

  Stream<String> _getCountStream(String type) {
    switch (type) {
      case 'Assignments':
        return _dbService.assignmentsStream().map((assignments) {
          final count = assignments.length;
          return '$count';
        });
      case 'Notes':
        return _dbService.notesStream().map((notes) {
          final count = notes.length;
          return '$count';
        });
      case 'Exams':
        return _dbService.examsStream().map((exams) {
          try {
            final count = exams.length;
            return '$count';
          } catch (e) {
            print('Error in Exams count: $e');
            return '0';
          }
        });
      case 'Notifications':
        return Stream.value('Settings');
      case 'CGPA':
        return _dbService.gradesStream().map((grades) {
          if (grades.isEmpty) {
            return '0';
          }
          double totalPoints = 0;
          double totalCredits = 0;
          for (var grade in grades) {
            totalPoints += (grade['gpa'] as num? ?? 0).toDouble() *
                (grade['credit'] as num? ?? 0).toDouble();
            totalCredits += (grade['credit'] as num? ?? 0).toDouble();
          }
          final cgpa = totalCredits == 0 ? 0 : totalPoints / totalCredits;
          return cgpa.toStringAsFixed(1);
        });
      case 'Attendance':
        if (user == null) return Stream.value('0%');
        final ref = FirebaseDatabase.instance.ref('attendance/${user!.uid}');
        return ref.onValue.map((event) {
          if (event.snapshot.value == null) return '0%';
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          if (data.isEmpty) return '0%';
          int present = 0;
          data.forEach((key, value) {
            final record = Map<String, dynamic>.from(value as Map);
            if (record['isPresent'] == true) present += 1;
          });
          final pct = (present / data.length) * 100.0;
          return '${pct.toStringAsFixed(0)}%';
        });
      default:
        return Stream.value('0');
    }
  }

  Future<void> _editName() async {
    final nameController = TextEditingController(
        text: _userProfile?.name ?? user?.displayName ?? '');

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Edit Name'),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
              labelText: 'Name', hintText: 'Enter your name'),
          autofocus: true,
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                if (user != null && nameController.text.trim().isNotEmpty) {
                  final newName = nameController.text.trim();
                  await _dbService
                      .updateUserProfile(user!.uid, {'name': newName});
                  setState(() {
                    _userProfile = UserModel(
                      uid: _userProfile!.uid,
                      email: user!.email ?? '',
                      name: newName,
                      photoUrl: _userProfile!.photoUrl,
                      studentId: _userProfile!.studentId,
                    );
                  });
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('Name updated successfully!')));
                    Navigator.pop(context);
                  }
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                      content:
                          Text('Failed to update name. Please try again.')));
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildGreetingCard(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [
                  const Color(0xFF1A1A2E),
                  const Color(0xFF16213E),
                  const Color(0xFF0F3460),
                ]
              : [
                  const Color(0xFF667EEA),
                  const Color(0xFF764BA2),
                  const Color(0xFFF093FB),
                ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: const [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isDark ? Colors.black : theme.colorScheme.primary)
                .withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: _editName,
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Good ${_getGreeting()}, ${_userProfile?.name ?? user?.displayName ?? 'Student'}',
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  DateFormat('EEEE, d MMMM y | h:mm:ss a').format(_currentTime),
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.school, size: 40, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildOverviewCard(
                'Assignments',
                Icons.assignment_turned_in,
                type: 'Assignments',
                color: const Color(0xFF42A5F5),
                onTap: () => Navigator.pushNamed(context, '/assignments'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildOverviewCard(
                'Notes',
                Icons.note,
                type: 'Notes',
                color: const Color(0xFF66BB6A),
                onTap: () => Navigator.pushNamed(context, '/notes'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildOverviewCard(
                'Exams',
                Icons.quiz,
                type: 'Exams',
                color: const Color(0xFF8E24AA),
                onTap: () => Navigator.pushNamed(context, '/exams'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildOverviewCard(
                'CGPA',
                Icons.grade,
                type: 'CGPA',
                color: const Color(0xFFAB47BC),
                onTap: () => Navigator.pushNamed(context, '/cgpa'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOverviewCard(String title, IconData icon,
      {required String type, required Color color, VoidCallback? onTap}) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(10),
          boxShadow: const [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                color: theme.colorScheme.onSurfaceVariant,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
            const SizedBox(height: 4),
            StreamBuilder<String>(
              stream: _getCountStream(type),
              builder: (context, snapshot) {
                final count = snapshot.data ?? '0';
                return Text(
                  count,
                  style: TextStyle(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _configureTimer() async {
    final durationController = TextEditingController(text: '25');

    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Configure Study Timer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: durationController,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: const InputDecoration(
                  labelText: 'Duration (minutes)',
                  hintText: 'Enter study session duration'),
              onSubmitted: (value) {
                if (value.isNotEmpty) {
                  final duration = int.tryParse(value);
                  if (duration != null && duration > 0) {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StudyTimerScreen(duration: duration),
                      ),
                    );
                  }
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final duration = int.tryParse(durationController.text);
              if (duration != null && duration > 0) {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StudyTimerScreen(duration: duration),
                  ),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content:
                        Text('Please enter a valid duration (greater than 0)'),
                  ),
                );
              }
            },
            child: const Text('Start'),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1,
      children: [
        _buildQuickActionCard(
          context,
          icon: Icons.assignment_outlined,
          label: 'Assignments',
          type: 'Assignments',
          color: const Color(0xFF42A5F5), // Blue
          onTap: () {
            Navigator.pushNamed(context, '/assignments');
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.note_outlined,
          label: 'Notes',
          type: 'Notes',
          color: const Color(0xFF66BB6A), // Green
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotesScreen(),
              ),
            );
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.timer_outlined,
          label: 'Study Timer',
          type: 'Study Timer',
          color: const Color(0xFFFFA726), // Orange
          onTap: _configureTimer,
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.calculate_outlined,
          label: 'CGPA',
          type: 'CGPA',
          color: const Color(0xFFAB47BC), // Purple
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const CGPAScreen(),
              ),
            );
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.schedule_outlined,
          label: 'Class Schedule',
          type: 'Class Schedule',
          color: const Color(0xFFEF5350), // Red
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const ClassScheduleScreen(),
              ),
            );
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.add_task_outlined,
          label: 'Add Routine',
          type: 'Add Routine',
          color: const Color(0xFF26A69A), // Teal
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RoutineScreen(),
              ),
            );
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.quiz_outlined,
          label: 'Exams',
          type: 'Exams',
          color: const Color(0xFF8E24AA), // Purple
          onTap: () {
            Navigator.pushNamed(context, '/exams');
          },
        ),
        _buildQuickActionCard(
          context,
          icon: Icons.checklist_outlined,
          label: 'Attendance',
          type: 'Attendance',
          color: const Color(0xFF29B6F6), // Light Blue
          onTap: () {
            Navigator.pushNamed(context, '/attendance');
          },
        ),
      ],
    );
  }

  Widget _buildQuickActionCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String type,
    required Color color,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 4,
          ),
        ],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final base = (constraints.maxWidth + constraints.maxHeight) / 2;
            // Slightly smaller icons and text so they fit better inside cards
            final iconSize = (base * 0.32).clamp(0.0, 40.0).toDouble();
            final textSize = (base * 0.14).clamp(11.0, 14.0).toDouble();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: color, size: iconSize),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: textSize,
                        ),
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      FutureBuilder<String>(
                        future: _getNextReminderText(type),
                        builder: (context, snapshot) {
                          final text = snapshot.data ?? '';
                          if (text.isEmpty) return const SizedBox.shrink();
                          return Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 3),
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                              child: Text(
                              text,
                              style: TextStyle(
                                fontSize: 9,
                                color: color,
                                fontWeight: FontWeight.w600,
                              ),
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Bottom thick progress bar
                StreamBuilder<double>(
                  stream: _getProgressStream(type),
                  builder: (context, snapshot) {
                    final progress = snapshot.data ?? 0.0;
                    return SizedBox(
                      height: 6,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: color.withOpacity(0.15),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                          minHeight: 6,
                        ),
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<String> _getNextReminderText(String type) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('notif_list') ?? [];

      if (list.isEmpty) return '';

      // Filter reminders based on type
      final now = DateTime.now();
      DateTime? nextReminder;

      for (final item in list) {
        try {
          final data = jsonDecode(item);
          final time = DateTime.parse(data['time']);
          final channel = data['channel'] as String;

          // Skip if already shown or past
          if (data['shown'] == true || time.isBefore(now)) continue;

          // Match type to channel
          bool matches = false;
          // Removed Class Schedule reminder display
          if (type == 'Assignments' && channel == 'assignment_reminders')
            matches = true;
          if (type == 'Exams' && channel == 'exam_reminders') matches = true;

          if (matches) {
            if (nextReminder == null || time.isBefore(nextReminder)) {
              nextReminder = time;
            }
          }
        } catch (e) {
          // Skip invalid items
        }
      }

      if (nextReminder == null) return '';

      // Format time difference
      final diff = nextReminder.difference(now);
      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h';
      } else {
        return '${diff.inDays}d';
      }
    } catch (e) {
      return '';
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Morning';
    } else if (hour < 17) {
      return 'Afternoon';
    } else {
      return 'Evening';
    }
  }

  String _getInitial() {
    if (_userProfile != null && _userProfile!.name.isNotEmpty) {
      return _userProfile!.name[0].toUpperCase();
    }
    if (user?.displayName != null && user!.displayName!.isNotEmpty) {
      return user!.displayName![0].toUpperCase();
    }
    return 'S';
  }

  Widget _buildDrawer(BuildContext context) {
    final theme = Theme.of(context);

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
                    backgroundImage: _userProfile?.photoUrl != null
                        ? NetworkImage(_userProfile!.photoUrl!)
                        : null,
                    child: _userProfile?.photoUrl == null
                        ? Text(
                            _getInitial(),
                            style: TextStyle(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 24,
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _userProfile?.name ?? user?.displayName ?? 'Student',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _userProfile?.studentId ?? 'Student ID',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const ListTile(
              leading: Icon(Icons.dashboard),
              title: Text('Dashboard'),
              selected: true,
            ),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('Assignments'),
              onTap: () => Navigator.pushNamed(context, '/assignments'),
            ),
            ListTile(
              leading: const Icon(Icons.note),
              title: const Text('Notes'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotesScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.schedule),
              title: const Text('Routine'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RoutineScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.calculate),
              title: const Text('CGPA Calculator'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CGPAScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.check_circle),
              title: const Text('Attendance'),
              onTap: () => Navigator.pushNamed(context, '/attendance'),
            ),
            const Spacer(),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Settings'),
              onTap: () => Navigator.pushNamed(context, '/settings'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Logout'),
              onTap: () async {
                await FirebaseAuth.instance.signOut();
                if (mounted) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                      '/login', (Route<dynamic> route) => false);
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
