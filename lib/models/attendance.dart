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

  Future<double> getOverallPercentage(String semester) async {
    if (_user == null) return 0.0;
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return 0.0;
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    int present = 0;
    int total = 0;
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester) {
        total += 1;
        if (record.isPresent) present += 1;
      }
    });
    if (total == 0) return 0.0;
    return (present / total) * 100.0;
  }

  Future<List<WeekAttendancePoint>> getWeeklyProgress(String semester) async {
    if (_user == null) return [];
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return [];
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    final semesterRecords = <AttendanceRecord>[];
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester) {
        semesterRecords.add(record);
      }
    });
    if (semesterRecords.isEmpty) return [];
    semesterRecords.sort((a, b) => a.date.compareTo(b.date));
    int cumulativePresent = 0;
    int cumulativeTotal = 0;
    final points = <WeekAttendancePoint>[];
    int? currentWeek;
    for (final r in semesterRecords) {
      final weekOfYear = _getWeekOfYear(r.date);
      cumulativeTotal += 1;
      if (r.isPresent) cumulativePresent += 1;
      if (currentWeek == null || weekOfYear != currentWeek) {
        currentWeek = weekOfYear;
        final percent = cumulativeTotal == 0
            ? 0.0
            : (cumulativePresent / cumulativeTotal) * 100.0;
        points.add(
            WeekAttendancePoint(weekOfYear: weekOfYear, percentage: percent));
      } else {
        // Replace last point with updated cumulative percentage for same week
        final percent = (cumulativePresent / cumulativeTotal) * 100.0;
        points[points.length - 1] =
            WeekAttendancePoint(weekOfYear: weekOfYear, percentage: percent);
      }
    }
    return points;
  }

  int _getWeekOfYear(DateTime date) {
    // ISO week calculation simplified
    final firstDayOfYear = DateTime(date.year, 1, 1);
    final daysOffset = firstDayOfYear.weekday - DateTime.monday;
    final firstMonday = firstDayOfYear.subtract(Duration(days: daysOffset));
    final diff = date.difference(firstMonday).inDays;
    return (diff / 7).floor() + 1;
  }

  Future<int> getPresentCountForDate(String semester, DateTime date) async {
    if (_user == null) return 0;
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return 0;
    final dateString = date.toIso8601String().split('T')[0];
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    int present = 0;
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester &&
          record.date.toIso8601String().split('T')[0] == dateString &&
          record.isPresent) {
        present += 1;
      }
    });
    return present;
  }

  Future<int> getCurrentStreak(String semester) async {
    if (_user == null) return 0;
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return 0;
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    final presentDates = <String>{};
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester && record.isPresent) {
        presentDates.add(record.date.toIso8601String().split('T')[0]);
      }
    });
    int streak = 0;
    DateTime cursor = DateTime.now();
    while (presentDates.contains(cursor.toIso8601String().split('T')[0])) {
      streak += 1;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Future<int> getClassesNeededForTarget(
      String semester, double targetPercent) async {
    if (_user == null) return 0;
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return 0;
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    int present = 0;
    int total = 0;
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester) {
        total += 1;
        if (record.isPresent) present += 1;
      }
    });
    if (total == 0) return 0; // Nothing recorded yet
    final currentPct = total == 0 ? 0 : (present / total) * 100.0;
    if (currentPct >= targetPercent) return 0;
    final T = targetPercent / 100.0;
    // k >= (T*total - present) / (1 - T)
    final needed = (T * total - present) / (1 - T);
    final k = needed.ceil();
    return k < 0 ? 0 : k;
  }

  Future<Map<String, bool>> getTodayStatuses(
      String semester, DateTime date) async {
    if (_user == null) return {};
    final snapshot = await _attendanceRef.get();
    if (!snapshot.exists || snapshot.value == null) return {};
    final dateString = date.toIso8601String().split('T')[0];
    final attendanceMap = Map<String, dynamic>.from(snapshot.value as Map);
    final statusMap = <String, bool>{}; // classId -> isPresent
    attendanceMap.forEach((key, value) {
      final record = AttendanceRecord.fromJson(
          key, Map<String, dynamic>.from(value as Map));
      if (record.semester == semester &&
          record.date.toIso8601String().split('T')[0] == dateString) {
        statusMap[record.classId] = record.isPresent;
      }
    });
    return statusMap;
  }
}

class WeekAttendancePoint {
  final int weekOfYear;
  final double percentage;
  WeekAttendancePoint({required this.weekOfYear, required this.percentage});
}
