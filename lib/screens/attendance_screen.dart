import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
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
    setState(() {
      _attendancePercentages = percentages;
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
                // Attendance percentages overview
                if (_attendancePercentages.isNotEmpty)
                  Card(
                    margin: const EdgeInsets.all(16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Attendance Overview',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          ..._attendancePercentages.entries.map((entry) {
                            final percentage = entry.value;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(entry.key),
                                  ),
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

  Future<void> _markAttendance(
      String classId, String subjectName, bool isPresent) async {
    await _attendanceService.markAttendance(
        _selectedSemester, classId, subjectName, DateTime.now(), isPresent);
    _loadAttendancePercentages();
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
