class Exam {
  final String id;
  final String subjectName;
  final String semester;
  final String type; // 'mid-term' or 'final'
  final DateTime date;
  final String time; // e.g., '10:00 AM'
  final String room;
  final String? notes;

  Exam({
    required this.id,
    required this.subjectName,
    required this.semester,
    required this.type,
    required this.date,
    required this.time,
    required this.room,
    this.notes,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'subjectName': subjectName,
      'semester': semester,
      'type': type,
      'date': date.toIso8601String(),
      'time': time,
      'room': room,
      'notes': notes,
    };
  }

  factory Exam.fromJson(Map<String, dynamic> json) {
    DateTime date;
    try {
      if (json['date'] is int) {
        date = DateTime.fromMillisecondsSinceEpoch(json['date']);
      } else if (json['date'] is String) {
        date = DateTime.parse(json['date']);
      } else {
        date = DateTime.now();
      }
    } catch (e) {
      date = DateTime.now();
    }

    return Exam(
      id: (json['id'] ?? '').toString(),
      subjectName: (json['subjectName'] ?? '').toString(),
      semester: (json['semester'] ?? '').toString(),
      type: (json['type'] ?? '').toString(),
      date: date,
      time: (json['time'] ?? '').toString(),
      room: (json['room'] ?? '').toString(),
      notes: json['notes']?.toString(),
    );
  }
}
