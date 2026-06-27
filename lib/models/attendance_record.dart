import 'package:cloud_firestore/cloud_firestore.dart';

/// One attendance record per (student, date). Stored in the top-level
/// `attendance_records` collection with a composite document id of the form
/// `<studentId>_<YYYYMMDD>` so marking is an idempotent upsert.
class AttendanceRecord {
  final String id; // `<studentId>_<YYYYMMDD>`
  final String studentId;
  final String mosqueId;
  final DateTime date; // midnight, local — what we key by
  final bool isPresent;
  final String markedBy; // auth uid
  final DateTime? markedAt;

  const AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.mosqueId,
    required this.date,
    required this.isPresent,
    required this.markedBy,
    this.markedAt,
  });

  /// Render a date as `YYYYMMDD` — used in the composite document id and for
  /// stable equality of "same day" across timezones.
  static String dateKey(DateTime d) {
    final mm = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '${d.year}$mm$dd';
  }

  static String idFor(String studentId, DateTime date) =>
      '${studentId}_${dateKey(date)}';

  Map<String, dynamic> toMap() => {
        'studentId': studentId,
        'mosqueId': mosqueId,
        'date': Timestamp.fromDate(DateTime(date.year, date.month, date.day)),
        'dateKey': dateKey(date),
        'isPresent': isPresent,
        'markedBy': markedBy,
        'markedAt': markedAt != null
            ? Timestamp.fromDate(markedAt!)
            : FieldValue.serverTimestamp(),
      };

  factory AttendanceRecord.fromMap(String id, Map<String, dynamic> map) {
    final ts = map['markedAt'];
    return AttendanceRecord(
      id: id,
      studentId: (map['studentId'] ?? '') as String,
      mosqueId: (map['mosqueId'] ?? '') as String,
      date: (map['date'] as Timestamp).toDate(),
      isPresent: (map['isPresent'] ?? false) as bool,
      markedBy: (map['markedBy'] ?? '') as String,
      markedAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}
