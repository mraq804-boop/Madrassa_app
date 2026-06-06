import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/models/course.dart';

void main() {
  group('Course', () {
    final start = DateTime.utc(2026, 6, 1);
    final end = DateTime.utc(2026, 6, 30);

    test('toMap produces expected Firestore payload', () {
      final c = Course(
        id: 'abc',
        title: 'Tajweed Basics',
        description: 'Intro short course',
        posterUrl: 'https://example.com/poster.jpg',
        startDate: start,
        endDate: end,
        assignedMosqueIds: const ['m1', 'm2'],
      );

      final map = c.toMap();
      expect(map['title'], 'Tajweed Basics');
      expect(map['description'], 'Intro short course');
      expect(map['posterUrl'], 'https://example.com/poster.jpg');
      expect((map['startDate'] as Timestamp).toDate().isAtSameMomentAs(start),
          isTrue);
      expect(
          (map['endDate'] as Timestamp).toDate().isAtSameMomentAs(end), isTrue);
      expect(map['assignedMosqueIds'], ['m1', 'm2']);
      expect(map.containsKey('id'), isFalse,
          reason: 'id is the doc id, never stored in the doc');
    });

    test('fromMap round-trips Firestore Timestamp', () {
      final c = Course.fromMap('abc', {
        'title': 'T',
        'description': 'D',
        'posterUrl': null,
        'startDate': Timestamp.fromDate(start),
        'endDate': Timestamp.fromDate(end),
        'assignedMosqueIds': ['m1'],
      });
      expect(c.id, 'abc');
      expect(c.startDate.isAtSameMomentAs(start), isTrue);
      expect(c.endDate.isAtSameMomentAs(end), isTrue);
      expect(c.posterUrl, isNull);
      expect(c.assignedMosqueIds, ['m1']);
    });

    test('derived status is upcoming / active / ended based on dates', () {
      final now = DateTime.utc(2026, 6, 15);
      final upcoming = Course(
        id: 'a',
        title: 't',
        description: 'd',
        startDate: DateTime.utc(2026, 7, 1),
        endDate: DateTime.utc(2026, 7, 30),
        assignedMosqueIds: const [],
      );
      final active = Course(
        id: 'b',
        title: 't',
        description: 'd',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 30),
        assignedMosqueIds: const [],
      );
      final ended = Course(
        id: 'c',
        title: 't',
        description: 'd',
        startDate: DateTime.utc(2026, 5, 1),
        endDate: DateTime.utc(2026, 5, 30),
        assignedMosqueIds: const [],
      );
      expect(upcoming.statusAt(now), CourseStatus.upcoming);
      expect(active.statusAt(now), CourseStatus.active);
      expect(ended.statusAt(now), CourseStatus.ended);
    });
  });
}
