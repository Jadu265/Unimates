import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/attendance.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  final _user = FirebaseAuth.instance.currentUser;
  late final DatabaseReference _routinesRef;
  late final AttendanceService _attendanceService;
  String _selectedSemester = '1st';
  Map<String, double> _attendancePercentages = {};
  double _overallPercentage = 0.0;
  List<WeekAttendancePoint> _weeklyProgress = [];
  int _todayPresent = 0;
  int _todayTotal = 0;
  int _streak = 0;
  int _neededForTarget75 = 0;
  Map<String, bool> _todayStatuses = {}; // classId -> present?

  @override
  void initState() {
    super.initState();
    if (_user != null) {
      _routinesRef = FirebaseDatabase.instance.ref('routines/${_user.uid}');
    }
    _attendanceService = AttendanceService();
    _loadAttendancePercentages();
  }

  Future<void> _loadAttendancePercentages() async {
    final percentages =
        await _attendanceService.getAttendancePercentages(_selectedSemester);
    final overall =
        await _attendanceService.getOverallPercentage(_selectedSemester);
    final weekly =
        await _attendanceService.getWeeklyProgress(_selectedSemester);
    final streak = await _attendanceService.getCurrentStreak(_selectedSemester);
    final needed = await _attendanceService.getClassesNeededForTarget(
        _selectedSemester, 75.0);
    final todayStatuses = await _attendanceService.getTodayStatuses(
        _selectedSemester, DateTime.now());
    setState(() {
      _attendancePercentages = percentages;
      _overallPercentage = overall;
      _weeklyProgress = weekly;
      _streak = streak;
      _neededForTarget75 = needed;
      _todayStatuses = todayStatuses;
    });
  }

  void _computeTodaySummary(Map<String, dynamic> routinesMap) {
    final todayWeekday = DateFormat('EEEE').format(DateTime.now());
    final semesterSchedules = routinesMap.entries
        .where((entry) {
          final schedule = Map<String, dynamic>.from(entry.value as Map);
          return schedule['semester'] == _selectedSemester &&
              schedule['day'] == todayWeekday;
        })
        .map((entry) => Map<String, dynamic>.from(entry.value as Map))
        .toList();
    _todayTotal = semesterSchedules.length;
  }

  Future<void> _loadTodayPresentCount() async {
    final count = await _attendanceService.getPresentCountForDate(
        _selectedSemester, DateTime.now());
    setState(() {
      _todayPresent = count;
    });
  }

  String _getSemesterDisplayName(String semester) {
    switch (semester) {
      case '1st':
        return 'Semester 1';
      case '2nd':
        return 'Semester 2';
      case '3rd':
        return 'Semester 3';
      case '4th':
        return 'Semester 4';
      case '5th':
        return 'Semester 5';
      case '6th':
        return 'Semester 6';
      case '7th':
        return 'Semester 7';
      case '8th':
        return 'Semester 8';
      default:
        return semester;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance Tracker'),
        actions: [
          IconButton(
            tooltip: 'Debug routines',
            icon: const Icon(Icons.bug_report_outlined),
            onPressed: _debugShowRoutines,
          ),
        ],
      ),
      body: _user == null
          ? const Center(child: Text("Please log in to track attendance."))
          : Column(
              children: [
                // Semester selector
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: DropdownButtonFormField<String>(
                    value: _selectedSemester,
                    decoration: const InputDecoration(
                      labelText: 'Select Semester',
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      '1st',
                      '2nd',
                      '3rd',
                      '4th',
                      '5th',
                      '6th',
                      '7th',
                      '8th'
                    ]
                        .map((semester) => DropdownMenuItem(
                              value: semester,
                              child: Text(_getSemesterDisplayName(semester)),
                            ))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() {
                          _selectedSemester = value;
                        });
                        _loadAttendancePercentages();
                      }
                    },
                  ),
                ),
                // Overview + Today + Graph
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    children: [
                      if (_attendancePercentages.isNotEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Today Summary',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 8),
                                Text(
                                  'Present: $_todayPresent / $_todayTotal',
                                  style: const TextStyle(fontSize: 14),
                                ),
                                const SizedBox(height: 4),
                                Text('Streak: $_streak day(s)',
                                    style: const TextStyle(fontSize: 14)),
                                if (_neededForTarget75 > 0)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4.0),
                                    child: Text(
                                      'Need $_neededForTarget75 more consecutive class(es) to reach 75%',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                Text('Overall Semester',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 4),
                                LinearProgressIndicator(
                                  value: _overallPercentage / 100.0,
                                  minHeight: 10,
                                  backgroundColor: Colors.grey.shade300,
                                  color: _overallPercentage >= 75
                                      ? Colors.green
                                      : Colors.orange,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${_overallPercentage.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _overallPercentage >= 75
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text('Per Subject',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 8),
                                ..._attendancePercentages.entries.map((entry) {
                                  final percentage = entry.value;
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      children: [
                                        Expanded(child: Text(entry.key)),
                                        Text(
                                          '${percentage.toStringAsFixed(1)}%',
                                          style: TextStyle(
                                            color: percentage >= 75
                                                ? Colors.green
                                                : Colors.red,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      if (_weeklyProgress.isNotEmpty)
                        Card(
                          margin: const EdgeInsets.only(top: 12),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Semester Progress (Weekly)',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 180,
                                  child: LineChart(
                                    LineChartData(
                                      minY: 0,
                                      maxY: 100,
                                      titlesData: FlTitlesData(
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 40,
                                            interval: 25,
                                          ),
                                        ),
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            getTitlesWidget: (value, meta) {
                                              return Text('W${value.toInt()}');
                                            },
                                          ),
                                        ),
                                        topTitles: const AxisTitles(),
                                        rightTitles: const AxisTitles(),
                                      ),
                                      gridData: FlGridData(show: true),
                                      borderData: FlBorderData(show: true),
                                      lineBarsData: [
                                        LineChartBarData(
                                          spots: _weeklyProgress
                                              .map((p) => FlSpot(
                                                  p.weekOfYear.toDouble(),
                                                  p.percentage))
                                              .toList(),
                                          isCurved: true,
                                          dotData: const FlDotData(show: true),
                                          color: Colors.blue,
                                          barWidth: 3,
                                        )
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Class schedule with attendance marking
                Expanded(
                  child: StreamBuilder(
                    stream: _routinesRef.onValue,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (!snapshot.hasData ||
                          snapshot.data?.snapshot.value == null) {
                        return const Center(
                            child: Text('No schedule added yet.'));
                      }

                      final routinesMap = Map<String, dynamic>.from(
                          snapshot.data!.snapshot.value as Map);
                      _computeTodaySummary(routinesMap);
                      _loadTodayPresentCount();
                      final semesterSchedules = routinesMap.entries
                          .where((entry) {
                            final schedule =
                                Map<String, dynamic>.from(entry.value as Map);
                            return schedule['semester'] == _selectedSemester;
                          })
                          .map((entry) => MapEntry(entry.key,
                              Map<String, dynamic>.from(entry.value as Map)))
                          .toList();

                      if (semesterSchedules.isEmpty) {
                        return const Center(
                            child: Text('No classes found for this semester.'));
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: semesterSchedules.length,
                        itemBuilder: (context, index) {
                          final entry = semesterSchedules[index];
                          final classId = entry.key;
                          final schedule = entry.value;
                          final subjectName =
                              schedule['subjectName'] ?? 'No Subject';
                          final day = schedule['day'] ?? 'No Day';
                          final startTime = schedule['startTime'] ?? 'No Time';
                          final room = schedule['room'] ?? 'No Room';
                          final building =
                              schedule['building'] ?? 'No Building';

                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            child: ExpansionTile(
                              title: Text(subjectName),
                              subtitle:
                                  Text('$day at $startTime, $room $building'),
                              children: [
                                // Today's attendance
                                ListTile(
                                  title: const Text('Today\'s Attendance'),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.check_circle,
                                            color: Colors.green),
                                        onPressed: () => _markAttendance(
                                            classId, subjectName, true),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.cancel,
                                            color: Colors.red),
                                        onPressed: () => _markAttendance(
                                            classId, subjectName, false),
                                      ),
                                    ],
                                  ),
                                ),
                                if (_todayStatuses[classId] != null)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16.0, vertical: 4),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Chip(
                                        label: Text(_todayStatuses[classId]!
                                            ? 'Marked: Present'
                                            : 'Marked: Absent'),
                                        backgroundColor:
                                            _todayStatuses[classId]!
                                                ? Colors.green.shade100
                                                : Colors.red.shade100,
                                      ),
                                    ),
                                  ),
                                // Quick attendance for past week
                                ...List.generate(7, (i) {
                                  final date = DateTime.now()
                                      .subtract(Duration(days: i));
                                  return ListTile(
                                    title: Text(DateFormat('MMM dd, yyyy')
                                        .format(date)),
                                    trailing: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          icon: const Icon(
                                              Icons.check_circle_outline,
                                              color: Colors.green),
                                          onPressed: () =>
                                              _markAttendanceForDate(classId,
                                                  subjectName, date, true),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                              Icons.cancel_outlined,
                                              color: Colors.red),
                                          onPressed: () =>
                                              _markAttendanceForDate(classId,
                                                  subjectName, date, false),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _debugShowRoutines() async {
    try {
      if (_user == null) return;
      final ref = FirebaseDatabase.instance.ref('routines/${_user!.uid}');
      final snap = await ref.get();
      final value = snap.value;
      // Print to console for logs
      // ignore: avoid_print
      print('[Attendance Debug] routines snapshot: $value');

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Routines Snapshot'),
          content: SingleChildScrollView(
            child: Text(value == null ? 'No data' : value.toString()),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    } catch (e, st) {
      // ignore: avoid_print
      print('[Attendance Debug] Error: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Debug error: $e')),
      );
    }
  }

  Future<void> _markAttendance(
      String classId, String subjectName, bool isPresent) async {
    final previousStatus = _todayStatuses[classId];
    await _attendanceService.markAttendance(
        _selectedSemester, classId, subjectName, DateTime.now(), isPresent);
    await _loadAttendancePercentages();
    setState(() {
      // Adjust _todayPresent count based on transition
      if (previousStatus == null) {
        // First time marking today
        if (isPresent) _todayPresent += 1;
      } else {
        // Already marked, toggling
        if (previousStatus == false && isPresent) {
          _todayPresent += 1; // Absent → Present
        } else if (previousStatus == true && !isPresent) {
          _todayPresent -= 1; // Present → Absent
        }
      }
      _todayStatuses[classId] = isPresent;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content:
              Text('Attendance marked as ${isPresent ? 'present' : 'absent'}')),
    );
  }

  Future<void> _markAttendanceForDate(
      String classId, String subjectName, DateTime date, bool isPresent) async {
    await _attendanceService.markAttendance(
        _selectedSemester, classId, subjectName, date, isPresent);
    _loadAttendancePercentages();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Attendance marked for ${DateFormat('MMM dd').format(date)}')),
    );
  }
}
