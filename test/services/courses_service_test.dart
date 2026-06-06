import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/models/course.dart';
import 'package:madrassa_app/services/firebase_service.dart';

void main() {
  group('FirebaseService courses', () {
    late FakeFirebaseFirestore fake;
    late FirebaseService service;

    setUp(() {
      fake = FakeFirebaseFirestore();
      service = FirebaseService.forTesting(fake);
    });

    test('addCourse stores course and returns generated id', () async {
      final c = Course(
        id: '',
        title: 'Tajweed',
        description: 'd',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 30),
        assignedMosqueIds: const ['m1', 'm2'],
      );
      final id = await service.addCourse(c);
      expect(id, isNotEmpty);
      final doc = await fake.collection('courses').doc(id).get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['title'], 'Tajweed');
      expect(doc.data()!['assignedMosqueIds'], ['m1', 'm2']);
    });

    test('getCourses with no mosqueId returns all (admin path)', () async {
      await fake.collection('courses').add({
        'title': 'A',
        'description': '',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m1'],
      });
      await fake.collection('courses').add({
        'title': 'B',
        'description': '',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m2'],
      });
      final all = await service.getCourses();
      expect(all.length, 2);
    });

    test('getCourses with mosqueId returns only assigned (madrassa path)',
        () async {
      await fake.collection('courses').add({
        'title': 'A',
        'description': '',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m1'],
      });
      await fake.collection('courses').add({
        'title': 'B',
        'description': '',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m2'],
      });
      final forM1 = await service.getCourses(mosqueId: 'm1');
      expect(forM1.length, 1);
      expect(forM1.first.title, 'A');
    });

    test('updateCourse changes title', () async {
      final c = Course(
        id: '',
        title: 't',
        description: 'd',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 30),
        assignedMosqueIds: const [],
      );
      final id = await service.addCourse(c);
      await service.updateCourse(
        id,
        c.copyWith(title: 'new title'),
      );
      final docAfterUpdate = await fake.collection('courses').doc(id).get();
      expect(docAfterUpdate.data()!['title'], 'new title');
    });

    test('deleteCourse cascades to its registrations', () async {
      final cRef = await fake.collection('courses').add({
        'title': 't',
        'description': 'd',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 6, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 6, 30)),
        'assignedMosqueIds': ['m1'],
      });
      await fake.collection('course_registrations').add({
        'courseId': cRef.id, 'mosqueId': 'm1', 'name': 'A',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });
      await fake.collection('course_registrations').add({
        'courseId': cRef.id, 'mosqueId': 'm1', 'name': 'B',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });
      await fake.collection('course_registrations').add({
        'courseId': cRef.id, 'mosqueId': 'm2', 'name': 'C',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });
      await fake.collection('course_registrations').add({
        'courseId': 'other-course', 'mosqueId': 'm1', 'name': 'D',
        'registeredBy': 'u', 'registeredAt': Timestamp.now(),
      });

      await service.deleteCourse(cRef.id);

      final courseDoc = await fake.collection('courses').doc(cRef.id).get();
      expect(courseDoc.exists, isFalse);

      final remaining = await fake.collection('course_registrations').get();
      expect(remaining.docs.length, 1);
      expect(remaining.docs.first.data()['name'], 'D');
    });
  });
}
