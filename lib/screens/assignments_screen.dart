import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../models/assignment.dart';

class AssignmentsScreen extends StatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  State<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends State<AssignmentsScreen> {
  final _database = FirebaseDatabase.instance;
  final _user = FirebaseAuth.instance.currentUser;
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _courseController = TextEditingController();
  final _facultyController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  String _selectedPriority = 'Medium';

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _courseController.dispose();
    _facultyController.dispose();
    super.dispose();
  }

  Future<void> _saveAssignment({Assignment? assignment}) async {
    if (!_formKey.currentState!.validate()) return;
    final isEditing = assignment != null;

    final combinedDateTime = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );

    final assignmentData = {
      'title': _titleController.text,
      'description': _descController.text,
      'dueDate': combinedDateTime.millisecondsSinceEpoch,
      'dueTime': {'hour': _selectedTime.hour, 'minute': _selectedTime.minute},
      'courseCode': _courseController.text,
      'facultyName': _facultyController.text,
      'priority': _selectedPriority,
      'isCompleted': isEditing ? assignment.isCompleted : false,
    };

    if (isEditing) {
      await _database
          .ref('assignments/${_user!.uid}/${assignment.id}')
          .update(assignmentData);
    } else {
      await _database
          .ref('assignments/${_user!.uid}')
          .push()
          .set(assignmentData);
    }

    // Notifications will be automatically scheduled by ReminderManager

    if (!mounted) return;
    Navigator.pop(context);
    _resetForm();
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _titleController.clear();
    _descController.clear();
    _courseController.clear();
    _facultyController.clear();
    setState(() {
      _selectedDate = DateTime.now();
      _selectedTime = TimeOfDay.now();
      _selectedPriority = 'Medium';
    });
  }

  Future<void> _toggleAssignment(Assignment assignment) async {
    await _database
        .ref('assignments/${_user!.uid}/${assignment.id}')
        .update({'isCompleted': !assignment.isCompleted});
  }

  Future<void> _deleteAssignment(String id) async {
    await _database.ref('assignments/${_user!.uid}/$id').remove();
  }

  void _showAddOrEditDialog({Assignment? assignment}) {
    final isEditing = assignment != null;

    _titleController.text = isEditing ? assignment.title : '';
    _descController.text = isEditing ? assignment.description : '';
    _courseController.text = isEditing ? assignment.courseCode : '';
    _facultyController.text = isEditing ? assignment.facultyName : '';
    _selectedDate = isEditing ? assignment.dueDate : DateTime.now();
    _selectedTime =
        isEditing ? (assignment.dueTime ?? TimeOfDay.now()) : TimeOfDay.now();
    _selectedPriority = isEditing ? assignment.priority : 'Medium';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
              left: 16,
              right: 16,
              top: 16,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isEditing ? 'Edit Assignment' : 'Add New Assignment',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _titleController,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) =>
                        v?.isEmpty == true ? 'Please enter a title' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _courseController,
                          decoration:
                              const InputDecoration(labelText: 'Course Code'),
                          validator: (v) => v?.isEmpty == true
                              ? 'Please enter course code'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _facultyController,
                          decoration:
                              const InputDecoration(labelText: 'Faculty Name'),
                          validator: (v) => v?.isEmpty == true
                              ? 'Please enter faculty name'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descController,
                    decoration: const InputDecoration(labelText: 'Description'),
                    maxLines: 3,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Due Date'),
                          subtitle: Text(
                              DateFormat('MMM dd, yyyy').format(_selectedDate)),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _selectedDate,
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                            );
                            if (date != null) {
                              setModalState(() => _selectedDate = date);
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedPriority,
                          decoration:
                              const InputDecoration(labelText: 'Priority'),
                          items: ['High', 'Medium', 'Low']
                              .map((p) =>
                                  DropdownMenuItem(value: p, child: Text(p)))
                              .toList(),
                          onChanged: (v) =>
                              setModalState(() => _selectedPriority = v!),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Due Time'),
                          subtitle: Text(_selectedTime.format(context)),
                          onTap: () async {
                            final time = await showTimePicker(
                              context: context,
                              initialTime: _selectedTime,
                            );
                            if (time != null) {
                              setModalState(() => _selectedTime = time);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _saveAssignment(assignment: assignment),
                    child: Text(isEditing ? 'Save Changes' : 'Add Assignment'),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _showDeleteConfirmation(String assignmentId) async {
    return showDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Assignment'),
          content:
              const Text('Are you sure you want to delete this assignment?'),
          actions: <Widget>[
            TextButton(
              child: const Text('Cancel'),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              onPressed: () {
                _deleteAssignment(assignmentId);
                Navigator.of(context).pop();
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  Color _getPriorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return Colors.red;
      case 'medium':
        return Colors.orange;
      case 'low':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  Widget _buildAssignmentStats(
      List<Assignment> assignments, BuildContext context) {
    final theme = Theme.of(context);
    final total = assignments.length;
    final completed = assignments.where((a) => a.isCompleted).length;
    final pending = total - completed;
    final overdue = assignments
        .where((a) =>
            a.getDueDateTime().isBefore(DateTime.now()) && !a.isCompleted)
        .length;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            theme.colorScheme.primary,
            theme.colorScheme.primary.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Assignment Progress',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatCard(
                  'Total', total.toString(), Icons.assignment, Colors.white),
              _buildStatCard('Completed', completed.toString(), Icons.task_alt,
                  Colors.lightGreenAccent),
              _buildStatCard('Pending', pending.toString(),
                  Icons.pending_actions, Colors.orangeAccent),
              _buildStatCard('Overdue', overdue.toString(), Icons.warning_amber,
                  Colors.redAccent),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(
      String label, String value, IconData icon, Color color) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
        title: const Text('Assignments'),
        foregroundColor: theme.colorScheme.onSurface,
      ),
      body: StreamBuilder(
        stream: _database
            .ref('assignments/${_user!.uid}')
            .orderByChild('dueDate')
            .onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return Column(
              children: [
                _buildAssignmentStats([], context),
                const Expanded(
                  child: Center(
                    child: Text('No assignments yet. Add one to get started!'),
                  ),
                ),
              ],
            );
          }

          final data = snapshot.data!.snapshot.value as Map;
          final assignments = data.entries
              .map((e) => Assignment.fromJson(
                  e.key, Map<String, dynamic>.from(e.value as Map)))
              .toList()
            ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

          return Column(
            children: [
              _buildAssignmentStats(assignments, context),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: assignments.length,
                  itemBuilder: (context, index) {
                    final assignment = assignments[index];
                    final dueDateTime = assignment.getDueDateTime();
                    final dueIn = dueDateTime.difference(DateTime.now());
                    final isOverdue =
                        dueIn.isNegative && !assignment.isCompleted;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {/* Show details dialog */},
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(4, 16, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Checkbox(
                                    value: assignment.isCompleted,
                                    onChanged: (_) =>
                                        _toggleAssignment(assignment),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(assignment.title,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 4),
                                        Text(
                                            'Faculty: ${assignment.facultyName}',
                                            style: TextStyle(
                                                color: theme.colorScheme
                                                    .onSurfaceVariant,
                                                fontSize: 13)),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit_outlined),
                                        onPressed: () => _showAddOrEditDialog(
                                            assignment: assignment),
                                        tooltip: 'Edit Assignment',
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete_outline,
                                            color: Colors.redAccent),
                                        onPressed: () =>
                                            _showDeleteConfirmation(
                                                assignment.id),
                                        tooltip: 'Delete Assignment',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Text(assignment.courseCode,
                                        style: TextStyle(
                                            color: theme.colorScheme.primary,
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color:
                                          _getPriorityColor(assignment.priority)
                                              .withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(assignment.priority,
                                        style: TextStyle(
                                            color: _getPriorityColor(
                                                assignment.priority),
                                            fontWeight: FontWeight.bold)),
                                  ),
                                  const Spacer(),
                                  Icon(Icons.event,
                                      size: 16,
                                      color: isOverdue
                                          ? Colors.red
                                          : Colors.grey[600]),
                                  const SizedBox(width: 4),
                                  Text(
                                    isOverdue
                                        ? 'Overdue by ${-dueIn.inDays} days'
                                        : assignment.getFormattedDueDateTime(),
                                    style: TextStyle(
                                        color: isOverdue
                                            ? Colors.red
                                            : Colors.grey[600],
                                        fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddOrEditDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }
}
