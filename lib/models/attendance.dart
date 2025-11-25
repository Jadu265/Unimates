import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class AttendanceRecord {
  final String id;
  final String classId; // Reference to the routine key
  final String subjectName;
  final String semester;
  final DateTime date;
  final bool isPresent;

  AttendanceRecord({
    required this.id,
    required this.classId,
    required this.subjectName,
    required this.semester,
    required this.date,
    required this.isPresent,
  });

  Map<String, dynamic> toJson() {
    return {
      'classId': classId,
      'subjectName': subjectName,
      'semester': semester,
      'date': date.toIso8601String(),
      'isPresent': isPresent,
    };
  }

  factory AttendanceRecord.fromJson(String id, Map<String, dynamic> json) {
    return AttendanceRecord(
      id: id,
      classId: json['classId'],
      subjectName: json['subjectName'],
      semester: json['semester'],
      date: DateTime.parse(json['date']),
      isPresent: json['isPresent'],
    );
  }
}

class AttendanceService {
  final _user = FirebaseAuth.instance.currentUser;
  late final DatabaseReference _attendanceRef;

  AttendanceService() {
    if (_user != null) {
      _attendanceRef = FirebaseDatabase.instance.ref('attendance/${_user.uid}');
    }
  }

  Future<void> markAttendance(String semester, String classId,
      String subjectName, DateTime date, bool isPresent) async {
    if (_user == null) return;

    final recordId = '${classId}_${date.toIso8601String().split('T')[0]}';
    final record = AttendanceRecord(
      id: recordId,
      classId: classId,
      subjectName: subjectName,
      semester: semester,
      date: date,
      isPresent: isPresent,
    );

    await _attendanceRef.child(recordId).set(record.toJson());
  }

  Future<Map<String, double>> getAttendancePercentages(String semester) async {
    if (_user == null) return {};

    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return {};

    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    final subjectAttendance = <String, List<bool>>{};

    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester) {
        subjectAttendance
            .putIfAbsent(record.subjectName, () => [])
            .add(record.isPresent);
      }
    });

    final percentages = <String, double>{};
    subjectAttendance.forEach((subject, records) {
      final presentCount = records.where((present) => present).length;
      final percentage =
          records.isEmpty ? 0.0 : (presentCount / records.length) * 100;
      percentages[subject] = percentage;
    });

    return percentages;
  }

  Future<List<AttendanceRecord>> getAttendanceRecords(
      String semester, String subjectName) async {
    if (_user == null) return [];

    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return [];

    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    final records = <AttendanceRecord>[];

    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester && record.subjectName == subjectName) {
        records.add(record);
      }
    });

    return records;
  }
}
