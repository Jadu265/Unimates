import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class TestDataService {
  static final TestDataService _instance = TestDataService._internal();

  factory TestDataService() {
    return _instance;
  }

  TestDataService._internal();

  final FirebaseDatabase _db = FirebaseDatabase.instance;

  Future<void> initializeTestData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      String uid = user.uid;

      // Check if data already exists
      final DatabaseReference examsRef = _db.ref('exams/$uid');
      final examsSnapshot = await examsRef.get();

      // Only add test data if no exams exist
      if (!examsSnapshot.exists) {
        await _addTestExams(uid);
      }

      // Check and add test notes
      final DatabaseReference notesRef = _db.ref('notes/$uid');
      final notesSnapshot = await notesRef.get();

      if (!notesSnapshot.exists) {
        await _addTestNotes(uid);
      }

      // Check and add test routine
      final DatabaseReference routineRef = _db.ref('routines/$uid');
      final routineSnapshot = await routineRef.get();

      if (!routineSnapshot.exists) {
        await _addTestRoutine(uid);
      }

      print('✅ Test data initialized successfully!');
    } catch (e) {
      print('❌ Error initializing test data: $e');
      rethrow;
    }
  }

  Future<void> _addTestExams(String uid) async {
    try {
      final now = DateTime.now();
      final nextMonth = now.add(const Duration(days: 30));

      final exams = {
        'exam1': {
          'subjectName': 'Calculus I',
          'examDate': nextMonth.toString(),
          'examTime': '10:00',
          'examType': 'Midterm',
          'examDuration': '2 hours',
          'marks': 100,
          'description': 'Test exam for Calculus I',
          'location': 'Room 101',
          'totalMarks': 100,
          'semester': 1,
        },
        'exam2': {
          'subjectName': 'English Literature',
          'examDate': nextMonth.add(const Duration(days: 7)).toString(),
          'examTime': '14:00',
          'examType': 'Final',
          'examDuration': '3 hours',
          'marks': 100,
          'description': 'Test exam for English Literature',
          'location': 'Room 202',
          'totalMarks': 100,
          'semester': 1,
        },
      };

      await _db.ref('exams/$uid').set(exams);
      print('✅ Test exams added!');
    } catch (e) {
      print('❌ Error adding test exams: $e');
    }
  }

  Future<void> _addTestNotes(String uid) async {
    try {
      final now = DateTime.now();

      final notes = {
        'note1': {
          'title': 'Calculus Chapter 5 - Integration',
          'content':
              'Key concepts:\n1. Indefinite integrals\n2. Definite integrals\n3. Fundamental theorem of calculus',
          'category': 'Mathematics',
          'createdAt': now.millisecondsSinceEpoch,
          'updatedAt': now.millisecondsSinceEpoch,
          'isFavorite': true,
        },
        'note2': {
          'title': 'English Essay Tips',
          'content':
              'Tips for writing better essays:\n1. Clear thesis statement\n2. Strong evidence\n3. Good conclusion',
          'category': 'English',
          'createdAt': now.millisecondsSinceEpoch,
          'updatedAt': now.millisecondsSinceEpoch,
          'isFavorite': false,
        },
      };

      await _db.ref('notes/$uid').set(notes);
      print('✅ Test notes added!');
    } catch (e) {
      print('❌ Error adding test notes: $e');
    }
  }

  Future<void> _addTestRoutine(String uid) async {
    try {
      final routine = {
        'routine1': {
          'className': 'Calculus I - Lecture',
          'semester': '1st',
          'day': 'Monday',
          'startTime': '10:00',
          'endTime': '11:30',
          'room': '101',
          'instructor': 'Dr. Smith',
          'building': 'Science Building',
        },
        'routine2': {
          'className': 'English Literature - Tutorial',
          'semester': '1st',
          'day': 'Wednesday',
          'startTime': '14:00',
          'endTime': '15:30',
          'room': '202',
          'instructor': 'Prof. Johnson',
          'building': 'Arts Building',
        },
      };

      await _db.ref('routines/$uid').set(routine);
      print('✅ Test routine added!');
    } catch (e) {
      print('❌ Error adding test routine: $e');
    }
  }

  Future<void> clearTestData() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      String uid = user.uid;

      // Remove all test data
      await _db.ref('exams/$uid').remove();
      await _db.ref('notes/$uid').remove();
      await _db.ref('routines/$uid').remove();

      print('✅ Test data cleared successfully!');
    } catch (e) {
      print('❌ Error clearing test data: $e');
      rethrow;
    }
  }

  Future<void> removeTestExams() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      await _db.ref('exams/${user.uid}').remove();
      print('✅ Test exams removed!');
    } catch (e) {
      print('❌ Error removing test exams: $e');
      rethrow;
    }
  }

  Future<void> removeTestNotes() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      await _db.ref('notes/${user.uid}').remove();
      print('✅ Test notes removed!');
    } catch (e) {
      print('❌ Error removing test notes: $e');
      rethrow;
    }
  }

  Future<void> removeTestRoutines() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }
      await _db.ref('routines/${user.uid}').remove();
      print('✅ Test routines removed!');
    } catch (e) {
      print('❌ Error removing test routines: $e');
      rethrow;
    }
  }
}
