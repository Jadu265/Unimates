import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class Assignment {
  final String id;
  final String title;
  final String description;
  final DateTime dueDate;
  final TimeOfDay? dueTime; // New time field
  final String courseCode;
  final String facultyName;
  final String priority;
  bool isCompleted;

  Assignment({
    required this.id,
    required this.title,
    required this.description,
    required this.dueDate,
    this.dueTime,
    required this.courseCode,
    required this.facultyName,
    required this.priority,
    this.isCompleted = false,
  });

  factory Assignment.fromJson(String id, Map<String, dynamic> json) {
    return Assignment(
      id: id,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      dueDate: DateTime.fromMillisecondsSinceEpoch(json['dueDate'] ?? 0),
      dueTime: json['dueTime'] != null
          ? TimeOfDay(
              hour: json['dueTime']['hour'] ?? 0,
              minute: json['dueTime']['minute'] ?? 0)
          : null,
      courseCode: json['courseCode'] ?? '',
      facultyName: json['facultyName'] ?? '',
      priority: json['priority'] ?? 'Medium',
      isCompleted: json['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'dueDate': dueDate.millisecondsSinceEpoch,
      'dueTime': dueTime != null
          ? {'hour': dueTime!.hour, 'minute': dueTime!.minute}
          : null,
      'courseCode': courseCode,
      'facultyName': facultyName,
      'priority': priority,
      'isCompleted': isCompleted,
    };
  }

  // Helper method to get combined DateTime
  DateTime getDueDateTime() {
    if (dueTime != null) {
      return DateTime(dueDate.year, dueDate.month, dueDate.day, dueTime!.hour,
          dueTime!.minute);
    }
    return dueDate;
  }

  // Helper method to format due date/time display
  String getFormattedDueDateTime() {
    if (dueTime != null) {
      return '${DateFormat('MMM dd, yyyy').format(dueDate)} at ${dueTime!.hour}:${dueTime!.minute.toString().padLeft(2, '0')}';
    }
    return DateFormat('MMM dd, yyyy').format(dueDate);
  }
}
