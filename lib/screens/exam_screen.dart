import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/exam.dart';
import '../services/database_service.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key});

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final _dbService = DatabaseService();

  @override
  void initState() {
    super.initState();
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
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Exams'),
        backgroundColor: theme.colorScheme.surface,
        foregroundColor: theme.colorScheme.onSurface,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddExamDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<List<Exam>>(
        stream: _dbService.examsStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final exams = snapshot.data!;
          if (exams.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.quiz_outlined,
                    size: 64,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'No exams scheduled',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap + to add your first exam',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          // Group exams by semester
          final groupedExams = <String, List<Exam>>{};
          for (final exam in exams) {
            groupedExams.putIfAbsent(exam.semester, () => []).add(exam);
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: groupedExams.length,
            itemBuilder: (context, index) {
              final semester = groupedExams.keys.elementAt(index);
              final semesterExams = groupedExams[semester]!;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      _getSemesterDisplayName(semester),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...semesterExams.map((exam) => _buildExamCard(exam)),
                  if (index < groupedExams.length - 1)
                    const SizedBox(height: 16),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildExamCard(Exam exam) {
    final theme = Theme.of(context);
    final now = DateTime.now();
    final isUpcoming = exam.date.isAfter(now);
    final daysUntil = exam.date.difference(now).inDays;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.quiz,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exam.subjectName,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${exam.type.toUpperCase()} Exam',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _showEditExamDialog(context, exam);
                        break;
                      case 'delete':
                        _showDeleteExamDialog(context, exam);
                        break;
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit'),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  DateFormat('MMM dd, yyyy').format(exam.date),
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(width: 16),
                Icon(
                  Icons.access_time,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  exam.time,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.room,
                  size: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  exam.room,
                  style: theme.textTheme.bodyMedium,
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: isUpcoming
                        ? Colors.green.withOpacity(0.1)
                        : Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isUpcoming
                        ? daysUntil == 0
                            ? 'Today'
                            : '$daysUntil days left'
                        : 'Past',
                    style: TextStyle(
                      color: isUpcoming ? Colors.green : Colors.red,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
            if (exam.notes != null && exam.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                exam.notes!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showAddExamDialog(BuildContext context) {
    _showExamDialog(context, null);
  }

  void _showEditExamDialog(BuildContext context, Exam exam) {
    _showExamDialog(context, exam);
  }

  void _showExamDialog(BuildContext context, Exam? exam) {
    final isEditing = exam != null;
    final subjectController =
        TextEditingController(text: exam?.subjectName ?? '');
    final semesterController =
        TextEditingController(text: exam?.semester ?? '');
    final roomController = TextEditingController(text: exam?.room ?? '');
    final notesController = TextEditingController(text: exam?.notes ?? '');
    String selectedSemester = exam?.semester ?? '';
    String selectedType = exam?.type ?? 'mid-term';
    DateTime selectedDate = exam?.date ?? DateTime.now();
    TimeOfDay selectedTime = exam?.time != null
        ? TimeOfDay(
            hour: int.parse(exam!.time.split(':')[0]),
            minute: int.parse(exam.time.split(':')[1].split(' ')[0]),
          )
        : TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(isEditing ? 'Edit Exam' : 'Add Exam'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: subjectController,
                  decoration: const InputDecoration(
                    labelText: 'Subject Name',
                    hintText: 'Enter subject name',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: semesterController,
                  decoration: const InputDecoration(
                    labelText: 'Class/Semester',
                    hintText: 'Enter class/semester',
                  ),
                  onChanged: (value) {
                    selectedSemester = value;
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Exam Type',
                  ),
                  items: const [
                    DropdownMenuItem(
                        value: 'mid-term', child: Text('Mid-term')),
                    DropdownMenuItem(value: 'final', child: Text('Final')),
                  ],
                  onChanged: (value) {
                    setState(() {
                      selectedType = value!;
                    });
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () async {
                          final date = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: isEditing
                                ? selectedDate
                                    .subtract(const Duration(days: 365))
                                : DateTime.now(),
                            lastDate:
                                DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date != null) {
                            setState(() {
                              selectedDate = date;
                            });
                          }
                        },
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                            DateFormat('MMM dd, yyyy').format(selectedDate)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton.icon(
                        onPressed: () async {
                          final time = await showTimePicker(
                            context: context,
                            initialTime: selectedTime,
                          );
                          if (time != null) {
                            setState(() {
                              selectedTime = time;
                            });
                          }
                        },
                        icon: const Icon(Icons.access_time),
                        label: Text(selectedTime.format(context)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: roomController,
                  decoration: const InputDecoration(
                    labelText: 'Room',
                    hintText: 'Enter room number',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: notesController,
                  decoration: const InputDecoration(
                    labelText: 'Notes (Optional)',
                    hintText: 'Additional notes',
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (subjectController.text.isEmpty ||
                    selectedSemester.isEmpty ||
                    roomController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all required fields')),
                  );
                  return;
                }

                final timeString =
                    '${selectedTime.hour}:${selectedTime.minute.toString().padLeft(2, '0')} ${selectedTime.period.name.toUpperCase()}';

                final examData = Exam(
                  id: isEditing
                      ? exam.id
                      : DateTime.now().millisecondsSinceEpoch.toString(),
                  subjectName: subjectController.text.trim(),
                  semester: selectedSemester,
                  type: selectedType,
                  date: selectedDate,
                  time: timeString,
                  room: roomController.text.trim(),
                  notes: notesController.text.trim().isEmpty
                      ? null
                      : notesController.text.trim(),
                );

                try {
                  if (isEditing) {
                    await _dbService.updateExam(examData);
                  } else {
                    await _dbService.addExam(examData);
                  }

                  // Notifications will be automatically scheduled by ReminderManager

                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content:
                              Text(isEditing ? 'Exam updated' : 'Exam added')),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error: $e')),
                    );
                  }
                }
              },
              child: Text(isEditing ? 'Update' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteExamDialog(BuildContext context, Exam exam) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Exam'),
        content:
            Text('Are you sure you want to delete "${exam.subjectName}" exam?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              try {
                await _dbService.deleteExam(exam.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Exam deleted')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Error: $e')),
                  );
                }
              }
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
