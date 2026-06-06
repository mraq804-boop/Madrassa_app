import 'package:cloud_firestore/cloud_firestore.dart';

enum CourseStatus { upcoming, active, ended }

class Course {
  final String id;
  final String title;
  final String description;
  final String? posterUrl;
  final DateTime startDate;
  final DateTime endDate;
  final List<String> assignedMosqueIds;

  const Course({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.assignedMosqueIds,
    this.posterUrl,
  });

  CourseStatus statusAt(DateTime now) {
    if (now.isBefore(startDate)) return CourseStatus.upcoming;
    if (now.isAfter(endDate)) return CourseStatus.ended;
    return CourseStatus.active;
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'posterUrl': posterUrl,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'assignedMosqueIds': assignedMosqueIds,
    };
  }

  factory Course.fromMap(String id, Map<String, dynamic> map) {
    return Course(
      id: id,
      title: (map['title'] ?? '') as String,
      description: (map['description'] ?? '') as String,
      posterUrl: map['posterUrl'] as String?,
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      assignedMosqueIds:
          List<String>.from(map['assignedMosqueIds'] ?? const []),
    );
  }

  Course copyWith({
    String? title,
    String? description,
    String? posterUrl,
    DateTime? startDate,
    DateTime? endDate,
    List<String>? assignedMosqueIds,
  }) {
    return Course(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      posterUrl: posterUrl ?? this.posterUrl,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      assignedMosqueIds: assignedMosqueIds ?? this.assignedMosqueIds,
    );
  }
}
