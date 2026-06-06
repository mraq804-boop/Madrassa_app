import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/models/course_registration.dart';

void main() {
  group('CourseRegistration', () {
    test('toMap serializes all fields and uses serverTimestamp sentinel', () {
      final r = CourseRegistration(
        id: 'r1',
        courseId: 'c1',
        mosqueId: 'm1',
        studentId: 's1',
        name: 'Ahmed',
        fatherName: 'Yusuf',
        contactNumber: '+923000000000',
        registeredBy: 'uid-1',
        registeredAt: null,
      );
      final map = r.toMap();
      expect(map['courseId'], 'c1');
      expect(map['mosqueId'], 'm1');
      expect(map['studentId'], 's1');
      expect(map['name'], 'Ahmed');
      expect(map['fatherName'], 'Yusuf');
      expect(map['contactNumber'], '+923000000000');
      expect(map['registeredBy'], 'uid-1');
      expect(map['registeredAt'], isA<FieldValue>(),
          reason: 'new registrations use serverTimestamp sentinel');
      expect(map.containsKey('id'), isFalse);
    });

    test('fromMap handles missing optional fields', () {
      final ts = Timestamp.fromDate(DateTime.utc(2026, 5, 16, 10));
      final r = CourseRegistration.fromMap('r1', {
        'courseId': 'c1',
        'mosqueId': 'm1',
        'name': 'Ahmed',
        'registeredBy': 'uid-1',
        'registeredAt': ts,
      });
      expect(r.studentId, isNull);
      expect(r.fatherName, isNull);
      expect(r.contactNumber, isNull);
      expect(r.registeredAt, isNotNull);
      expect(r.registeredAt!.isAtSameMomentAs(ts.toDate()), isTrue);
    });

    test('isExistingStudent reflects studentId presence', () {
      final withStudent = CourseRegistration(
        id: 'r',
        courseId: 'c',
        mosqueId: 'm',
        name: 'n',
        registeredBy: 'u',
        studentId: 's1',
      );
      final without = CourseRegistration(
        id: 'r',
        courseId: 'c',
        mosqueId: 'm',
        name: 'n',
        registeredBy: 'u',
      );
      expect(withStudent.isExistingStudent, isTrue);
      expect(without.isExistingStudent, isFalse);
    });
  });
}
