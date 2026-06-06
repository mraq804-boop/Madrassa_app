import 'package:cloud_firestore/cloud_firestore.dart';

class CourseRegistration {
  final String id;
  final String courseId;
  final String mosqueId;
  final String? studentId;
  final String name;
  final String? fatherName;
  final String? contactNumber;
  final String registeredBy;
  final DateTime? registeredAt;

  const CourseRegistration({
    required this.id,
    required this.courseId,
    required this.mosqueId,
    required this.name,
    required this.registeredBy,
    this.studentId,
    this.fatherName,
    this.contactNumber,
    this.registeredAt,
  });

  bool get isExistingStudent => studentId != null && studentId!.isNotEmpty;

  /// Serializes for Firestore. New registrations leave `registeredAt` null;
  /// `toMap` substitutes a server timestamp sentinel.
  Map<String, dynamic> toMap() {
    return {
      'courseId': courseId,
      'mosqueId': mosqueId,
      'studentId': studentId,
      'name': name,
      'fatherName': fatherName,
      'contactNumber': contactNumber,
      'registeredBy': registeredBy,
      'registeredAt': registeredAt != null
          ? Timestamp.fromDate(registeredAt!)
          : FieldValue.serverTimestamp(),
    };
  }

  factory CourseRegistration.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['registeredAt'];
    return CourseRegistration(
      id: id,
      courseId: (map['courseId'] ?? '') as String,
      mosqueId: (map['mosqueId'] ?? '') as String,
      studentId: map['studentId'] as String?,
      name: (map['name'] ?? '') as String,
      fatherName: map['fatherName'] as String?,
      contactNumber: map['contactNumber'] as String?,
      registeredBy: (map['registeredBy'] ?? '') as String,
      registeredAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
