import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class CGPAScreen extends StatefulWidget {
  const CGPAScreen({super.key});

  @override
  State<CGPAScreen> createState() => _CGPAScreenState();
}

class _CGPAScreenState extends State<CGPAScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tabController;
  final _user = FirebaseAuth.instance.currentUser;
  final Map<int, List<Subject>> semesterSubjects = {
    1: [],
    2: [],
    3: [],
    4: [],
    5: [],
    6: [],
    7: [],
    8: []
  };
  final Map<String, String> subjectIds =
      {}; // Store Firebase IDs for edit/delete

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 9, vsync: this);
    _loadGradesFromFirebase();
  }

  void _loadGradesFromFirebase() {
    if (_user == null) return;
    final dbRef = FirebaseDatabase.instance.ref('grades/${_user.uid}');
    dbRef.onValue.listen((event) {
      if (event.snapshot.exists) {
        final allGrades =
            Map<String, dynamic>.from(event.snapshot.value as Map);
        semesterSubjects.forEach((key, value) => value.clear());
        subjectIds.clear();

        allGrades.forEach((key, value) {
          final gradeData = Map<String, dynamic>.from(value as Map);
          final subject = Subject(
            gradeData['name'],
            (gradeData['credit'] as num).toDouble(),
            gradeData['grade'],
          );
          final semester = gradeData['semester'] as int;
          final uniqueKey = '${semester}_${gradeData['name']}';
          subjectIds[uniqueKey] = key;

          if (semesterSubjects.containsKey(semester)) {
            semesterSubjects[semester]!.add(subject);
          }
        });
        if (mounted) {
          setState(() {});
        }
      }
    });
  }

  void _addSubject(Subject subject, int semester) {
    if (_user == null) return;
    final dbRef = FirebaseDatabase.instance.ref('grades/${_user.uid}').push();
    dbRef.set({
      'name': subject.name,
      'credit': subject.credit,
      'grade': subject.grade,
      'gpa': subject.gpa,
      'semester': semester,
    });
  }

  void _deleteSubject(int semester, String subjectName) async {
    final uniqueKey = '${semester}_$subjectName';
    final firebaseKey = subjectIds[uniqueKey];

    if (_user == null || firebaseKey == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Subject'),
        content: Text('Are you sure you want to delete "$subjectName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await FirebaseDatabase.instance
          .ref('grades/${_user.uid}/$firebaseKey')
          .remove();
    }
  }

  void _editSubject(int semester, Subject subject, String oldName) async {
    final result = await showDialog<Subject>(
      context: context,
      builder: (context) => EditSubjectDialog(subject: subject),
    );

    if (result != null && _user != null) {
      final uniqueKey = '${semester}_$oldName';
      final firebaseKey = subjectIds[uniqueKey];

      if (firebaseKey != null) {
        await FirebaseDatabase.instance
            .ref('grades/${_user.uid}/$firebaseKey')
            .update({
          'name': result.name,
          'credit': result.credit,
          'grade': result.grade,
          'gpa': result.gpa,
        });
      }
    }
  }

  double calculateSemesterGPA(List<Subject> subjects) {
    if (subjects.isEmpty) return 0.0;
    double totalPoints = 0;
    double totalCredits = 0;
    for (var s in subjects) {
      totalPoints += s.gpa * s.credit;
      totalCredits += s.credit;
    }
    return totalCredits == 0 ? 0 : (totalPoints / totalCredits);
  }

  double calculateOverallCGPA() {
    double totalPoints = 0;
    double totalCredits = 0;
    for (var subjects in semesterSubjects.values) {
      for (var s in subjects) {
        totalPoints += s.gpa * s.credit;
        totalCredits += s.credit;
      }
    }
    return totalCredits == 0 ? 0 : (totalPoints / totalCredits);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("CGPA Calculator"),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: [
            ...List.generate(8, (i) => Tab(text: 'Sem ${i + 1}')),
            const Tab(text: 'Overall'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          ...List.generate(8, (i) {
            final semester = i + 1;
            final subjects = semesterSubjects[semester]!;
            final semesterGPA = calculateSemesterGPA(subjects);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // GPA Card
                  Card(
                    elevation: 4,
                    color: theme.colorScheme.primary.withOpacity(0.1),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              Text(
                                semesterGPA.toStringAsFixed(2),
                                style: theme.textTheme.headlineLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              Text(
                                'Semester GPA',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              Text(
                                subjects
                                    .fold(0.0, (sum, s) => sum + s.credit)
                                    .toStringAsFixed(1),
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Credit Hours',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Subjects List
                  if (subjects.isNotEmpty) ...[
                    Text(
                      'Subjects',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...subjects
                        .map((s) => Card(
                              child: ListTile(
                                title: Text(s.name),
                                subtitle: Text(
                                    '${s.credit} Credits - Grade: ${s.grade}'),
                                trailing: PopupMenuButton(
                                  itemBuilder: (context) => [
                                    PopupMenuItem(
                                      child: const Text('Edit'),
                                      onTap: () =>
                                          _editSubject(semester, s, s.name),
                                    ),
                                    PopupMenuItem(
                                      child: const Text('Delete'),
                                      onTap: () =>
                                          _deleteSubject(semester, s.name),
                                    ),
                                  ],
                                ),
                              ),
                            ))
                        ,
                  ],

                  const SizedBox(height: 20),
                  AddSubjectForm(
                    onAdd: (subject) => _addSubject(subject, semester),
                  ),
                ],
              ),
            );
          }),

          // Overall CGPA Tab
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Overall GPA Card
                Card(
                  elevation: 4,
                  color: theme.colorScheme.primary.withOpacity(0.1),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Text(
                          calculateOverallCGPA().toStringAsFixed(2),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Overall CGPA',
                          style: theme.textTheme.titleMedium,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 32),

                // Bar Chart
                Text(
                  'Semester Wise Performance',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 300,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 4.0,
                      barGroups: semesterSubjects.entries.map((entry) {
                        return BarChartGroupData(x: entry.key, barRods: [
                          BarChartRodData(
                            toY: calculateSemesterGPA(entry.value),
                            color: theme.colorScheme.primary,
                            width: 20,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(4),
                              topRight: Radius.circular(4),
                            ),
                          )
                        ]);
                      }).toList(),
                      titlesData: FlTitlesData(
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 40,
                            interval: 1,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return Text('S${value.toInt()}');
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),
                      gridData: const FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                    ),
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

class EditSubjectDialog extends StatefulWidget {
  final Subject subject;

  const EditSubjectDialog({super.key, required this.subject});

  @override
  State<EditSubjectDialog> createState() => _EditSubjectDialogState();
}

class _EditSubjectDialogState extends State<EditSubjectDialog> {
  late TextEditingController _nameController;
  late TextEditingController _creditController;
  late String _selectedGrade;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.subject.name);
    _creditController =
        TextEditingController(text: widget.subject.credit.toString());
    _selectedGrade = widget.subject.grade;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _creditController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Subject'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(labelText: 'Subject Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _creditController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Credit Hours'),
            ),
            const SizedBox(height: 12),
            DropdownButton<String>(
              value: _selectedGrade,
              isExpanded: true,
              items: ['A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'D', 'F']
                  .map((grade) => DropdownMenuItem(
                        value: grade,
                        child: Text(grade),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedGrade = value);
                }
              },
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
          onPressed: () {
            final updated = Subject(
              _nameController.text,
              double.tryParse(_creditController.text) ?? 0,
              _selectedGrade,
            );
            Navigator.pop(context, updated);
          },
          child: const Text('Update'),
        ),
      ],
    );
  }
}

class Subject {
  String name;
  double credit;
  String grade;
  double gpa;

  Subject(this.name, this.credit, this.grade) : gpa = _gradeToPoint(grade);

  static double _gradeToPoint(String grade) {
    switch (grade) {
      case 'A+':
        return 4.00;
      case 'A':
        return 3.75;
      case 'A-':
        return 3.50;
      case 'B+':
        return 3.25;
      case 'B':
        return 3.00;
      case 'B-':
        return 2.75;
      case 'C+':
        return 2.50;
      case 'C':
        return 2.25;
      case 'D':
        return 2.00;
      default:
        return 0.00; // F
    }
  }
}

class AddSubjectForm extends StatefulWidget {
  final Function(Subject) onAdd;
  const AddSubjectForm({super.key, required this.onAdd});

  @override
  _AddSubjectFormState createState() => _AddSubjectFormState();
}

class _AddSubjectFormState extends State<AddSubjectForm> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController creditController = TextEditingController();
  String grade = 'A';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(top: 20),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Text(
              'Add New Subject',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: "Subject Name",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: creditController,
              decoration: InputDecoration(
                labelText: "Credit Hours",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: grade,
              decoration: InputDecoration(
                labelText: "Grade",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              items: ['A+', 'A', 'A-', 'B+', 'B', 'B-', 'C+', 'C', 'D', 'F']
                  .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                  .toList(),
              onChanged: (val) => setState(() => grade = val!),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.isNotEmpty &&
                    creditController.text.isNotEmpty) {
                  widget.onAdd(Subject(nameController.text,
                      double.tryParse(creditController.text) ?? 0.0, grade));
                  nameController.clear();
                  creditController.clear();
                  setState(() => grade = 'A');

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Subject added successfully')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please fill all fields')),
                  );
                }
              },
              child: const Text('Add Subject'),
            ),
          ],
        ),
      ),
    );
  }
}
