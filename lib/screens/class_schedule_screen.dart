import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ClassScheduleScreen extends StatefulWidget {
  const ClassScheduleScreen({super.key});

  @override
  State<ClassScheduleScreen> createState() => _ClassScheduleScreenState();
}

class _ClassScheduleScreenState extends State<ClassScheduleScreen> {
  final _user = FirebaseAuth.instance.currentUser;
  late final DatabaseReference _routinesRef;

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
  void initState() {
    super.initState();
    if (_user != null) {
      _routinesRef = FirebaseDatabase.instance.ref('routines/${_user.uid}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Class Schedule'),
      ),
      body: _user == null
          ? const Center(child: Text("Please log in to see schedules."))
          : StreamBuilder(
              stream: _routinesRef.onValue,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (!snapshot.hasData ||
                    snapshot.data?.snapshot.value == null) {
                  return const Center(child: Text('No schedule added yet.'));
                }

                final routinesMap = Map<String, dynamic>.from(
                    snapshot.data!.snapshot.value as Map);

                // Group schedules by semester
                final groupedSchedules = <String, List<Map<String, dynamic>>>{};
                routinesMap.forEach((key, value) {
                  final schedule = Map<String, dynamic>.from(value as Map);
                  schedule['key'] = key; // Add the firebase key to the map
                  (groupedSchedules[schedule['semester']] ??= []).add(schedule);
                });

                final sortedSemesters = groupedSchedules.keys.toList()
                  ..sort((a, b) {
                    // Handle semester values like '1st', '2nd', etc.
                    final aNum =
                        int.tryParse(a.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                    final bNum =
                        int.tryParse(b.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
                    return aNum.compareTo(bNum);
                  });

                return ListView.builder(
                  padding: const EdgeInsets.all(8.0),
                  itemCount: sortedSemesters.length,
                  itemBuilder: (context, index) {
                    final semester = sortedSemesters[index];
                    final semesterSchedules = groupedSchedules[semester]!;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          vertical: 8, horizontal: 8),
                      clipBehavior: Clip.antiAlias,
                      elevation: 2,
                      child: ExpansionTile(
                        initiallyExpanded: true,
                        title: Text(_getSemesterDisplayName(semester),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        children: semesterSchedules.map((schedule) {
                          final theme = Theme.of(context);
                          return Container(
                            color: theme
                                .cardColor, // Use theme card color instead of hardcoded white
                            child: ListTile(
                              title: Text(
                                  schedule['subjectName'] ?? 'No Subject',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: theme.colorScheme.onSurface)),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                      '${schedule['day'] ?? 'No Day'} at ${schedule['startTime'] ?? 'No Time'} - ${schedule['endTime'] ?? 'No Time'}',
                                      style: TextStyle(
                                          color: theme
                                              .colorScheme.onSurfaceVariant)),
                                  const SizedBox(height: 2),
                                  Text(
                                      'Room: ${schedule['room'] ?? 'No Room'}, ${schedule['building'] ?? 'No Building'}',
                                      style: TextStyle(
                                          color: theme
                                              .colorScheme.onSurfaceVariant)),
                                ],
                              ),
                              trailing: IconButton(
                                icon: Icon(Icons.delete_outline,
                                    color: theme.colorScheme.error),
                                tooltip: 'Delete Schedule',
                                onPressed: () {
                                  _routinesRef.child(schedule['key']).remove();
                                },
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
