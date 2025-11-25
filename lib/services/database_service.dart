import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/exam.dart';

class DatabaseService {
  final DatabaseReference _db = FirebaseDatabase.instance.ref();

  // Get current user UID dynamically
  String? _getCurrentUid() {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Stream<Map<String, dynamic>?> userProfileStream(String uid) {
    return _db.child('users/$uid').onValue.map((event) {
      try {
        if (event.snapshot.value != null && event.snapshot.value is Map) {
          return Map<String, dynamic>.from(event.snapshot.value as Map);
        }
        return null;
      } catch (e) {
        print('Error parsing user profile: $e');
        return null;
      }
    });
  }

  Future<void> updateUserProfile(String uid, Map<String, dynamic> data) async {
    try {
      await _db.child('users/$uid').update(data);
      print('User profile updated successfully: $uid');
    } catch (e) {
      print('Error updating user profile: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> routinesStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);
    return _db.child('routines/$uid').onValue.map((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        return data.values
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      return [];
    });
  }

  Stream<List<Map<String, dynamic>>> assignmentsStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);
    return _db.child('assignments/$uid').onValue.map((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        return data.values
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      return [];
    });
  }

  Stream<List<Map<String, dynamic>>> notesStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);
    return _db.child('notes/$uid').onValue.map((event) {
      try {
        if (event.snapshot.value != null && event.snapshot.value is Map) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          return data.values
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        return [];
      } catch (e) {
        print('Error parsing notes data: $e');
        return [];
      }
    }).transform(StreamTransformer.fromHandlers(
      handleError: (error, stackTrace, sink) {
        print('Firebase error in notesStream: $error');
        sink.add([]);
      },
    ));
  }

  Future<void> addNote(Map<String, dynamic> note) async {
    final uid = _getCurrentUid();
    if (uid == null) throw Exception('User not authenticated');
    try {
      final noteId = _db.child('notes/$uid').push().key;
      if (noteId != null) {
        // Add default values for Google Notes-like features
        note['id'] = noteId;
        note['color'] = note['color'] ?? 0xFFFFFFFF;
        note['labels'] = note['labels'] ?? [];
        note['isArchived'] = note['isArchived'] ?? false;
        note['isPinned'] = note['isPinned'] ?? false;
        await _db.child('notes/$uid/$noteId').set(note);
        print('Note added successfully: $noteId');
      }
    } catch (e) {
      print('Error adding note: $e');
      rethrow;
    }
  }

  Future<void> updateNote(String noteId, Map<String, dynamic> note) async {
    final uid = _getCurrentUid();
    if (uid == null) throw Exception('User not authenticated');
    try {
      await _db.child('notes/$uid/$noteId').update(note);
      print('Note updated successfully: $noteId');
    } catch (e) {
      print('Error updating note: $e');
      rethrow;
    }
  }

  Future<void> deleteNote(String noteId) async {
    final uid = _getCurrentUid();
    if (uid == null) throw Exception('User not authenticated');
    try {
      await _db.child('notes/$uid/$noteId').remove();
      print('Note deleted successfully: $noteId');
    } catch (e) {
      print('Error deleting note: $e');
      rethrow;
    }
  }

  Stream<List<Map<String, dynamic>>> studySessionsStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);
    return _db.child('studySessions/$uid').onValue.map((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        return data.values
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      return [];
    });
  }

  Stream<List<Map<String, dynamic>>> gradesStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);
    return _db.child('grades/$uid').onValue.map((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        return data.values
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
      }
      return [];
    });
  }

  Stream<List<Exam>> examsStream() {
    final uid = _getCurrentUid();
    if (uid == null) return Stream.value([]);

    return _db.child('exams/$uid').onValue.map<List<Exam>>((event) {
      try {
        // Handle null case
        final value = event.snapshot.value;
        if (value == null) {
          return [];
        }

        // Handle non-map case
        if (value is! Map) {
          print('Exams: Expected Map but got ${value.runtimeType}');
          return [];
        }

        // Convert to Map<String, dynamic>
        final data = Map<String, dynamic>.from(value);
        final exams = <Exam>[];

        // Parse each exam
        data.forEach((key, examValue) {
          try {
            if (examValue is! Map) {
              print(
                  'Exam entry is not a Map: key=$key, type=${examValue.runtimeType}');
              return;
            }

            // Convert keys to strings to handle dynamic keys
            final examData = Map<String, dynamic>.fromEntries(
              (examValue).entries.map(
                    (entry) => MapEntry(entry.key.toString(), entry.value),
                  ),
            );
            final exam = Exam.fromJson(examData);
            exams.add(exam);
          } catch (e) {
            print('Failed to parse exam with key $key: $e');
            // Skip this exam and continue with others
          }
        });

        return exams;
      } catch (e) {
        print('Error in examsStream.map: $e');
        return [];
      }
    }).handleError(
      (error, stackTrace) {
        print('Firebase error in examsStream: $error\n$stackTrace');
        return <Exam>[];
      },
      test: (error) => true,
    );
  }

  Future<void> addExam(Exam exam) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    try {
      await _db.child('exams/$uid/${exam.id}').set(exam.toJson());
      print('Exam added successfully: ${exam.id}');
    } catch (e) {
      print('Error adding exam: $e');
      rethrow;
    }
  }

  Future<void> updateExam(Exam exam) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    try {
      await _db.child('exams/$uid/${exam.id}').update(exam.toJson());
      print('Exam updated successfully: ${exam.id}');
    } catch (e) {
      print('Error updating exam: $e');
      rethrow;
    }
  }

  Future<void> deleteExam(String examId) async {
    final uid = _getCurrentUid();
    if (uid == null) {
      throw Exception('User not authenticated');
    }
    try {
      await _db.child('exams/$uid/$examId').remove();
      print('Exam deleted successfully: $examId');
    } catch (e) {
      print('Error deleting exam: $e');
      rethrow;
    }
  }
}
