import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/models/course_registration.dart';
import 'package:madrassa_app/services/firebase_service.dart';

void main() {
  group('FirebaseService registrations', () {
    late FakeFirebaseFirestore fake;
    late FirebaseService service;

    setUp(() {
      fake = FakeFirebaseFirestore();
      service = FirebaseService.forTesting(fake);
    });

    test('addRegistration writes a doc and returns its id', () async {
      final id = await service.addRegistration(CourseRegistration(
        id: '',
        courseId: 'c1',
        mosqueId: 'm1',
        name: 'Ahmed',
        registeredBy: 'u1',
      ));
      expect(id, isNotEmpty);
      final doc =
          await fake.collection('course_registrations').doc(id).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['name'], 'Ahmed');
      expect(doc.data()!['mosqueId'], 'm1');
    });

    test('addRegistration rejects duplicate (courseId, studentId)', () async {
      await service.addRegistration(CourseRegistration(
        id: '', courseId: 'c1', mosqueId: 'm1',
        studentId: 's1', name: 'Ahmed', registeredBy: 'u1',
      ));
      expect(
        () => service.addRegistration(CourseRegistration(
          id: '', courseId: 'c1', mosqueId: 'm1',
          studentId: 's1', name: 'Ahmed (dup)', registeredBy: 'u1',
        )),
        throwsA(isA<DuplicateRegistrationException>()),
      );
    });

    test('addRegistration allows duplicate ad-hoc (no studentId)', () async {
      await service.addRegistration(CourseRegistration(
        id: '', courseId: 'c1', mosqueId: 'm1',
        name: 'Same Name', registeredBy: 'u1',
      ));
      final id = await service.addRegistration(CourseRegistration(
        id: '', courseId: 'c1', mosqueId: 'm1',
        name: 'Same Name', registeredBy: 'u1',
      ));
      expect(id, isNotEmpty);
    });

    test('getRegistrations filters by courseId and mosqueId', () async {
      await fake.collection('course_registrations').add({
        'courseId': 'c1', 'mosqueId': 'm1', 'name': 'A',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });
      await fake.collection('course_registrations').add({
        'courseId': 'c1', 'mosqueId': 'm2', 'name': 'B',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });
      await fake.collection('course_registrations').add({
        'courseId': 'c2', 'mosqueId': 'm1', 'name': 'C',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });

      final all = await service.getRegistrations();
      expect(all.length, 3);

      final c1Only = await service.getRegistrations(courseId: 'c1');
      expect(c1Only.length, 2);

      final c1m1 = await service.getRegistrations(courseId: 'c1', mosqueId: 'm1');
      expect(c1m1.length, 1);
      expect(c1m1.first.name, 'A');
    });

    test('deleteRegistration removes the doc', () async {
      final id = await service.addRegistration(CourseRegistration(
        id: '', courseId: 'c1', mosqueId: 'm1',
        name: 'X', registeredBy: 'u1',
      ));
      await service.deleteRegistration(id);
      final doc = await fake.collection('course_registrations').doc(id).get();
      expect(doc.exists, isFalse);
    });
  });
}
