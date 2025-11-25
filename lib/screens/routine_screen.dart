import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

// No longer a HiveObject
class ClassSchedule {
  String day;
  String subjectName;
  String subjectCode;
  String room;
  String building;
  String startTime;
  String endTime;
  String semester;

  ClassSchedule({
    required this.day,
    required this.subjectName,
    required this.subjectCode,
    required this.room,
    required this.building,
    required this.startTime,
    required this.endTime,
    required this.semester,
  });

  Map<String, dynamic> toJson() => {
        'day': day,
        'subjectName': subjectName,
        'subjectCode': subjectCode,
        'room': room,
        'building': building,
        'startTime': startTime,
        'endTime': endTime,
        'semester': semester,
      };
}

class RoutineScreen extends StatefulWidget {
  const RoutineScreen({super.key});

  @override
  State<RoutineScreen> createState() => _RoutineScreenState();
}

class _RoutineScreenState extends State<RoutineScreen> {
  final _formKey = GlobalKey<FormState>();
  final _user = FirebaseAuth.instance.currentUser;

  String _selectedSemester = '1st';
  String _selectedDay = 'Sunday';
  final List<String> days = [
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday'
  ];

  final _subjectNameController = TextEditingController();
  final _subjectCodeController = TextEditingController();
  final _roomController = TextEditingController();
  final _semesterController = TextEditingController();
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 30);
  TimeOfDay _endTime = const TimeOfDay(hour: 10, minute: 0);

  // Normalize semester value from any source
  String _normalizeSemester(dynamic value) {
    if (value == null) return '1st';
    final str = value.toString().toLowerCase();

    // Check if it's already correct format
    if (str == '1st' ||
        str == '2nd' ||
        str == '3rd' ||
        str == '4th' ||
        str == '5th' ||
        str == '6th' ||
        str == '7th' ||
        str == '8th') {
      return str;
    }

    // Convert number to ordinal
    if (str == '1') return '1st';
    if (str == '2') return '2nd';
    if (str == '3') return '3rd';
    if (str == '4') return '4th';
    if (str == '5') return '5th';
    if (str == '6') return '6th';
    if (str == '7') return '7th';
    if (str == '8') return '8th';

    return '1st'; // Default fallback
  }

  // Ensure semester is always set
  String _getValidatedSemester() {
    return _normalizeSemester(_selectedSemester);
  }

  @override
  void initState() {
    super.initState();
    // Ensure form is initialized properly
    _selectedSemester = _normalizeSemester(_selectedSemester);
    _selectedDay = 'Sunday';
  }

  @override
  void dispose() {
    _subjectNameController.dispose();
    _subjectCodeController.dispose();
    _roomController.dispose();
    _semesterController.dispose();
    super.dispose();
  }

  void _addClassSchedule() {
    if (!_formKey.currentState!.validate() || _user == null) return;

    final dbRef = FirebaseDatabase.instance.ref('routines/${_user.uid}').push();

    final schedule = ClassSchedule(
      day: _selectedDay,
      subjectName: _subjectNameController.text,
      subjectCode: _subjectCodeController.text,
      room: _roomController.text,
      building: '', // Empty since we combined room and building
      startTime: _startTime.format(context),
      endTime: _endTime.format(context),
      semester: _semesterController.text.isNotEmpty
          ? _semesterController.text
          : _getValidatedSemester(),
    );

    dbRef.set(schedule.toJson());

    // Notifications will be automatically scheduled by ReminderManager

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Class Added for Semester ${schedule.semester}!')),
    );

    _formKey.currentState!.reset();
    _subjectNameController.clear();
    _subjectCodeController.clear();
    _roomController.clear();
    _semesterController.clear();
    setState(() {
      _selectedSemester = '1st';
      _selectedDay = 'Sunday';
      _startTime = const TimeOfDay(hour: 8, minute: 30);
      _endTime = const TimeOfDay(hour: 10, minute: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Add Class Routine"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedDay.isEmpty ? 'Sunday' : _selectedDay,
                items: days
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                decoration: const InputDecoration(labelText: "Day"),
                onChanged: (val) =>
                    setState(() => _selectedDay = val ?? 'Sunday'),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                        controller: _subjectNameController,
                        decoration:
                            const InputDecoration(labelText: "Subject Name"),
                        validator: (v) => v!.isEmpty ? 'Required' : null),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                        controller: _subjectCodeController,
                        decoration:
                            const InputDecoration(labelText: "Subject Code"),
                        validator: (v) => v!.isEmpty ? 'Required' : null),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Theme.of(context).dividerColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Class/Semester',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _roomController,
                            decoration: const InputDecoration(
                              labelText: "Room & Building",
                              hintText: "e.g., Room 101, Main Building",
                            ),
                            validator: (v) => v!.isEmpty ? 'Required' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _semesterController,
                            decoration: const InputDecoration(
                              labelText: "Class/Semester",
                              hintText: "e.g., 1st Semester, CSE-101",
                            ),
                            validator: (v) => v!.isEmpty ? 'Required' : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ListTile(
                      title: Text("Start Time: ${_startTime.format(context)}"),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        TimeOfDay? picked = await showTimePicker(
                            context: context, initialTime: _startTime);
                        if (picked != null) setState(() => _startTime = picked);
                      },
                    ),
                  ),
                  Expanded(
                    child: ListTile(
                      title: Text("End Time: ${_endTime.format(context)}"),
                      trailing: const Icon(Icons.access_time),
                      onTap: () async {
                        TimeOfDay? picked = await showTimePicker(
                            context: context, initialTime: _endTime);
                        if (picked != null) setState(() => _endTime = picked);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _addClassSchedule,
                child: const Text('Add Class'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
