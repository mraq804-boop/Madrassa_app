# Short Courses Registration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add admin-managed short courses assigned to specific madrassas, with per-madrassa registration (existing students or ad-hoc people), and admin per-course drill-down across madrassas.

**Architecture:** Two new top-level Firestore collections (`courses`, `course_registrations`) following the existing flat-collection pattern. UI mirrors the existing list/detail/form trio used for students. Role-based scoping via `mosqueId` filter, enforced both in the UI and in a new `firestore.rules` file.

**Tech Stack:** Flutter (Dart), Firebase Firestore (`cloud_firestore` 5.x with `.count()` aggregation), Firebase Storage, Firebase Auth. Existing `FirebaseService` and `FirebaseStorageService` patterns. New dev dependency: `fake_cloud_firestore` for service-layer tests.

**Reference spec:** `docs/superpowers/specs/2026-05-16-short-courses-registration-design.md`

---

## Known v1 omissions

These specced edge-case behaviors are intentionally **not** built in v1 because the cost outweighs the value. Documenting them so reviewers know they were considered:

- **"(former student)" tag** for orphaned registrations (studentId set, student deleted): would require a per-row Firestore lookup or a pre-fetch of all students for the relevant mosque on every detail view. Current implementation tags rows as `(ad-hoc)` only when `studentId` is null; rows with a deleted-student reference render with the snapshotted name and no special marker. Acceptable because the snapshot data is still complete.

## Test Strategy Notes

- **Models** — full TDD with `flutter_test` unit tests. Pure Dart, fast.
- **Service layer** — TDD using `fake_cloud_firestore` for the high-value logic (scope filtering, duplicate-registration prevention, cascade delete). Thin wrapper methods (e.g., `getCourseById`) verified manually.
- **UI screens** — no widget tests (consistent with existing project — only one unit test exists at `test/utils/cnic_formatter_test.dart`). Each UI task ends with explicit manual verification steps in Chrome. **If a UI behavior can't be verified manually, say so — do not claim success.**
- **firestore.rules** — visual review against the spec table. Emulator-based testing is optional.

---

## Task 0: Setup

**Files:**
- Modify: `pubspec.yaml`

- [ ] **Step 1: Initialize git if not already a repo**

Run from project root:
```bash
git rev-parse --is-inside-work-tree 2>/dev/null || git init && git add -A && git commit -m "chore: initial commit before short-courses feature"
```
Expected: either prints `true` (already a repo, no commit made) or initializes and commits the existing state.

- [ ] **Step 2: Add `fake_cloud_firestore` dev dependency**

Edit `pubspec.yaml` — under `dev_dependencies:`, add the line shown:
```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^3.0.0
  fake_cloud_firestore: ^2.5.2
```

- [ ] **Step 3: Install dependencies**

Run: `flutter pub get`
Expected: `Got dependencies!` (or `Changed N dependencies!`). No errors.

- [ ] **Step 4: Commit**

```bash
git add pubspec.yaml pubspec.lock
git commit -m "chore: add fake_cloud_firestore for service tests"
```

---

## Task 1: `Course` model

**Files:**
- Create: `lib/models/course.dart`
- Create: `test/models/course_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/models/course_test.dart`:
```dart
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
      expect((map['startDate'] as Timestamp).toDate(), start);
      expect((map['endDate'] as Timestamp).toDate(), end);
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
      expect(c.startDate, start);
      expect(c.endDate, end);
      expect(c.posterUrl, isNull);
      expect(c.assignedMosqueIds, ['m1']);
    });

    test('derived status is upcoming / active / ended based on dates', () {
      final now = DateTime.utc(2026, 6, 15);
      final upcoming = Course(
        id: 'a', title: 't', description: 'd',
        startDate: DateTime.utc(2026, 7, 1),
        endDate: DateTime.utc(2026, 7, 30),
        assignedMosqueIds: const [],
      );
      final active = Course(
        id: 'b', title: 't', description: 'd',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 30),
        assignedMosqueIds: const [],
      );
      final ended = Course(
        id: 'c', title: 't', description: 'd',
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models/course_test.dart`
Expected: FAIL — `Course` not defined / `lib/models/course.dart` does not exist.

- [ ] **Step 3: Implement `Course`**

Create `lib/models/course.dart`:
```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models/course_test.dart`
Expected: All 3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/models/course.dart test/models/course_test.dart
git commit -m "feat(courses): add Course model with derived status"
```

---

## Task 2: `CourseRegistration` model

**Files:**
- Create: `lib/models/course_registration.dart`
- Create: `test/models/course_registration_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/models/course_registration_test.dart`:
```dart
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
      expect(r.registeredAt, ts.toDate());
    });

    test('isExistingStudent reflects studentId presence', () {
      final withStudent = CourseRegistration(
        id: 'r', courseId: 'c', mosqueId: 'm',
        name: 'n', registeredBy: 'u', studentId: 's1',
      );
      final without = CourseRegistration(
        id: 'r', courseId: 'c', mosqueId: 'm',
        name: 'n', registeredBy: 'u',
      );
      expect(withStudent.isExistingStudent, isTrue);
      expect(without.isExistingStudent, isFalse);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/models/course_registration_test.dart`
Expected: FAIL — `CourseRegistration` not defined.

- [ ] **Step 3: Implement `CourseRegistration`**

Create `lib/models/course_registration.dart`:
```dart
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
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/models/course_registration_test.dart`
Expected: All 3 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/models/course_registration.dart test/models/course_registration_test.dart
git commit -m "feat(courses): add CourseRegistration model"
```

---

## Task 3: `FirebaseService` — course CRUD with scope filtering

**Files:**
- Modify: `lib/services/firebase_service.dart` (append new methods + private helpers)
- Create: `test/services/courses_service_test.dart`

- [ ] **Step 1: Write the failing test**

Create `test/services/courses_service_test.dart`:
```dart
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
        id: '', // ignored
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
        'title': 'A', 'description': '', 'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m1'],
      });
      await fake.collection('courses').add({
        'title': 'B', 'description': '', 'posterUrl': null,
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
        'title': 'A', 'description': '', 'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m1'],
      });
      await fake.collection('courses').add({
        'title': 'B', 'description': '', 'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 1, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 1, 30)),
        'assignedMosqueIds': ['m2'],
      });
      final forM1 = await service.getCourses(mosqueId: 'm1');
      expect(forM1.length, 1);
      expect(forM1.first.title, 'A');
    });

    test('updateCourse does not overwrite createdAt', () async {
      final c = Course(
        id: '', title: 't', description: 'd',
        startDate: DateTime.utc(2026, 6, 1),
        endDate: DateTime.utc(2026, 6, 30),
        assignedMosqueIds: const [],
      );
      final id = await service.addCourse(c);
      final docAfterAdd = await fake.collection('courses').doc(id).get();
      final createdAt = docAfterAdd.data()!['createdAt'];

      await service.updateCourse(
        id,
        c.copyWith(title: 'new title'),
      );

      final docAfterUpdate = await fake.collection('courses').doc(id).get();
      expect(docAfterUpdate.data()!['title'], 'new title');
      expect(docAfterUpdate.data()!['createdAt'], createdAt);
    });
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/courses_service_test.dart`
Expected: FAIL — `FirebaseService.forTesting` and course methods don't exist.

- [ ] **Step 3: Add a test-only constructor to `FirebaseService`**

Open `lib/services/firebase_service.dart`. Replace the class header:
```dart
class FirebaseService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
```
with:
```dart
class FirebaseService {
  final FirebaseFirestore _firestore;

  FirebaseService() : _firestore = FirebaseFirestore.instance;

  /// Test-only: inject a fake Firestore.
  @visibleForTesting
  FirebaseService.forTesting(FirebaseFirestore firestore)
      : _firestore = firestore;
```

Then at the top of the file, add the import if missing:
```dart
import 'package:flutter/foundation.dart';
```

- [ ] **Step 4: Add course CRUD methods + helpers**

At the end of `lib/services/firebase_service.dart` (before the closing `}`), add:
```dart
  // -------------------------------------------------------------------------
  // Course Operations
  // -------------------------------------------------------------------------
  Future<List<Course>> getCourses({String? mosqueId}) async {
    try {
      Query query = _firestore.collection('courses');
      if (mosqueId != null) {
        query = query.where('assignedMosqueIds', arrayContains: mosqueId);
      }
      final snap = await query.get();
      return snap.docs.map(_courseFromFirestore).toList();
    } catch (e) {
      print('Error getting courses: $e');
      return [];
    }
  }

  Future<Course?> getCourseById(String id) async {
    try {
      final doc = await _firestore.collection('courses').doc(id).get();
      if (!doc.exists) return null;
      return _courseFromFirestore(doc);
    } catch (e) {
      print('Error getting course: $e');
      return null;
    }
  }

  Future<String> addCourse(Course course) async {
    final data = course.toMap();
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    final ref = await _firestore.collection('courses').add(data);
    return ref.id;
  }

  Future<void> updateCourse(String id, Course course) async {
    final data = course.toMap();
    data['updatedAt'] = FieldValue.serverTimestamp();
    // Never overwrite createdAt on update.
    await _firestore.collection('courses').doc(id).update(data);
  }

  Course _courseFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Course.fromMap(doc.id, data);
  }
```

Also add the import at the top of the file:
```dart
import '../models/course.dart';
```

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/services/courses_service_test.dart`
Expected: All 4 tests pass.

- [ ] **Step 6: Commit**

```bash
git add lib/services/firebase_service.dart test/services/courses_service_test.dart
git commit -m "feat(courses): course CRUD on FirebaseService with mosqueId scope"
```

---

## Task 4: `FirebaseService` — `deleteCourse` with cascade

**Files:**
- Modify: `lib/services/firebase_service.dart`
- Modify: `test/services/courses_service_test.dart`

- [ ] **Step 1: Add failing test for cascade delete**

Append to the existing `group('FirebaseService courses', () { ... })` in `test/services/courses_service_test.dart` (inside the closing `});`):
```dart
    test('deleteCourse cascades to its registrations', () async {
      // course
      final cRef = await fake.collection('courses').add({
        'title': 't', 'description': 'd', 'posterUrl': null,
        'startDate': Timestamp.fromDate(DateTime.utc(2026, 6, 1)),
        'endDate': Timestamp.fromDate(DateTime.utc(2026, 6, 30)),
        'assignedMosqueIds': ['m1'],
      });
      // three registrations for this course, plus one for a different course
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/courses_service_test.dart`
Expected: FAIL — `deleteCourse` not defined.

- [ ] **Step 3: Implement `deleteCourse` (with cascade)**

In `lib/services/firebase_service.dart`, inside the Course Operations block (right after `updateCourse`), add:
```dart
  /// Deletes the course and all its `course_registrations` in batches.
  /// Poster image (if any) is cleaned up by the caller via
  /// `FirebaseStorageService.deleteCoursePoster(courseId)` — not done here so
  /// this method has no Storage dependency.
  Future<void> deleteCourse(String id) async {
    // Batch-delete registrations referencing this course. Firestore batches
    // are capped at 500 ops, so chunk explicitly.
    const chunk = 500;
    while (true) {
      final regs = await _firestore
          .collection('course_registrations')
          .where('courseId', isEqualTo: id)
          .limit(chunk)
          .get();
      if (regs.docs.isEmpty) break;
      final batch = _firestore.batch();
      for (final d in regs.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
      if (regs.docs.length < chunk) break;
    }
    await _firestore.collection('courses').doc(id).delete();
  }
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/services/courses_service_test.dart`
Expected: All 5 tests pass.

- [ ] **Step 5: Commit**

```bash
git add lib/services/firebase_service.dart test/services/courses_service_test.dart
git commit -m "feat(courses): cascade delete registrations when deleting a course"
```

---

## Task 5: `FirebaseService` — registration methods

**Files:**
- Modify: `lib/services/firebase_service.dart`
- Create: `test/services/registrations_service_test.dart`

- [ ] **Step 1: Write failing tests**

Create `test/services/registrations_service_test.dart`:
```dart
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
      // Second with no studentId is allowed (no canonical identifier).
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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/services/registrations_service_test.dart`
Expected: FAIL — registration methods and `DuplicateRegistrationException` don't exist.

- [ ] **Step 3: Implement registration methods**

In `lib/services/firebase_service.dart`, add the import:
```dart
import '../models/course_registration.dart';
```

At the end of the class (before the final `}`), add:
```dart
  // -------------------------------------------------------------------------
  // Registration Operations
  // -------------------------------------------------------------------------
  Future<List<CourseRegistration>> getRegistrations({
    String? courseId,
    String? mosqueId,
  }) async {
    try {
      Query query = _firestore.collection('course_registrations');
      if (courseId != null) {
        query = query.where('courseId', isEqualTo: courseId);
      }
      if (mosqueId != null) {
        query = query.where('mosqueId', isEqualTo: mosqueId);
      }
      final snap = await query.get();
      return snap.docs.map(_registrationFromFirestore).toList();
    } catch (e) {
      print('Error getting registrations: $e');
      return [];
    }
  }

  Future<int> getRegistrationCount({
    required String courseId,
    String? mosqueId,
  }) async {
    try {
      Query query = _firestore
          .collection('course_registrations')
          .where('courseId', isEqualTo: courseId);
      if (mosqueId != null) {
        query = query.where('mosqueId', isEqualTo: mosqueId);
      }
      final agg = await query.count().get();
      return agg.count ?? 0;
    } catch (e) {
      print('Error counting registrations: $e');
      return 0;
    }
  }

  /// Throws [DuplicateRegistrationException] if a registration already exists
  /// for the same (courseId, studentId) pair. Ad-hoc (no studentId)
  /// registrations are not deduped.
  Future<String> addRegistration(CourseRegistration reg) async {
    if (reg.studentId != null && reg.studentId!.isNotEmpty) {
      final existing = await _firestore
          .collection('course_registrations')
          .where('courseId', isEqualTo: reg.courseId)
          .where('studentId', isEqualTo: reg.studentId)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        throw DuplicateRegistrationException(
          'Student ${reg.studentId} is already registered for course ${reg.courseId}',
        );
      }
    }
    final ref = await _firestore
        .collection('course_registrations')
        .add(reg.toMap());
    return ref.id;
  }

  Future<void> deleteRegistration(String id) async {
    await _firestore.collection('course_registrations').doc(id).delete();
  }

  CourseRegistration _registrationFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CourseRegistration.fromMap(doc.id, data);
  }
}

class DuplicateRegistrationException implements Exception {
  final String message;
  DuplicateRegistrationException(this.message);
  @override
  String toString() => 'DuplicateRegistrationException: $message';
}
```

**Note:** The closing `}` you see above is the existing closing brace of `FirebaseService`; the exception class lives *outside* the class. Place it at the bottom of the file.

- [ ] **Step 4: Run all service tests to verify**

Run: `flutter test test/services/`
Expected: All tests pass (Task 3+4 tests still pass, Task 5 tests now pass).

- [ ] **Step 5: Commit**

```bash
git add lib/services/firebase_service.dart test/services/registrations_service_test.dart
git commit -m "feat(courses): registration methods with duplicate prevention"
```

---

## Task 6: `firestore.rules`

**Files:**
- Create: `firestore.rules`
- Modify: `firebase.json` (register rules path if not already)

- [ ] **Step 1: Check `firebase.json` to see if a rules path is declared**

Run: `cat firebase.json`
If the output already contains a `"firestore": { "rules": "firestore.rules" }` block, skip step 2.

- [ ] **Step 2: Register rules in `firebase.json` (if needed)**

Open `firebase.json`. Inside the root object, add (alongside existing keys — do not remove anything):
```json
"firestore": {
  "rules": "firestore.rules"
}
```

- [ ] **Step 3: Create the rules file**

Create `firestore.rules`:
```
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {

    // ---- helpers ----
    function _userDoc() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data;
    }
    function isSignedIn() {
      return request.auth != null;
    }
    function isAdmin() {
      return isSignedIn() && _userDoc().role == 'admin';
    }
    function myMosqueId() {
      return _userDoc().mosqueId;
    }

    // ---- new constrained collections ----
    match /courses/{courseId} {
      allow read: if isAdmin()
        || (isSignedIn() && myMosqueId() in resource.data.assignedMosqueIds);
      allow create, update, delete: if isAdmin();
    }

    match /course_registrations/{regId} {
      allow read: if isAdmin()
        || (isSignedIn() && resource.data.mosqueId == myMosqueId());
      allow create: if isAdmin()
        || (isSignedIn() && request.resource.data.mosqueId == myMosqueId());
      allow delete: if isAdmin()
        || (isSignedIn() && resource.data.mosqueId == myMosqueId());
      allow update: if false; // registrations are create+delete only in v1
    }

    // ---- existing collections: auth-only baseline (preserves current
    // behavior; hardening is a separate effort, not v1 scope) ----
    match /mosques/{doc=**}        { allow read, write: if isSignedIn(); }
    match /students/{doc=**}       { allow read, write: if isSignedIn(); }
    match /faculty/{doc=**}        { allow read, write: if isSignedIn(); }
    match /departments/{doc=**}    { allow read, write: if isSignedIn(); }
    match /users/{doc=**}          { allow read, write: if isSignedIn(); }
  }
}
```

- [ ] **Step 4: Visual review against the spec table**

Spec section "Firestore security rules" defines six bullets. Check each is implemented:
- courses read: admin OR mosqueId ∈ assignedMosqueIds ✓
- courses write: admin only ✓
- registrations read: admin OR own mosqueId ✓
- registrations create: admin OR own mosqueId ✓
- registrations delete: admin OR own mosqueId ✓
- legacy collections: `if request.auth != null` ✓

- [ ] **Step 5: Commit**

```bash
git add firestore.rules firebase.json
git commit -m "feat(courses): firestore.rules for courses + auth-only baseline for legacy"
```

**Deployment note (do NOT run as part of this task):** rules take effect only when deployed with `firebase deploy --only firestore:rules`. Deployment is left to the user.

---

## Task 7: `courses_list_screen.dart`

**Files:**
- Create: `lib/screens/courses_list_screen.dart`

This task has no automated tests (UI screen, no existing widget-test infra). Manual verification in Chrome at end of task.

- [ ] **Step 1: Create the screen**

Create `lib/screens/courses_list_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'add_edit_course_screen.dart';
import 'course_detail_screen.dart';

class CoursesListScreen extends StatefulWidget {
  const CoursesListScreen({super.key});

  @override
  State<CoursesListScreen> createState() => _CoursesListScreenState();
}

class _CoursesListScreenState extends State<CoursesListScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  UserModel? _user;
  List<Course> _courses = const [];
  final Map<String, int> _countByCourse = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await _auth.getCurrentUserModel();
    final mosqueId = (user?.isMadrassa ?? false) ? user!.mosqueId : null;
    final courses = await _service.getCourses(mosqueId: mosqueId);

    final counts = <String, int>{};
    for (final c in courses) {
      counts[c.id] = await _service.getRegistrationCount(
        courseId: c.id,
        mosqueId: mosqueId,
      );
    }

    if (!mounted) return;
    setState(() {
      _user = user;
      _courses = courses;
      _countByCourse
        ..clear()
        ..addAll(counts);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _user?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: const Text('Short Courses')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.add),
              label: const Text('New Course'),
              onPressed: () async {
                final created = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => const AddEditCourseScreen(),
                  ),
                );
                if (created == true) _load();
              },
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _courses.isEmpty
                  ? ListView(children: const [
                      SizedBox(height: 200),
                      Center(child: Text('No courses yet.')),
                    ])
                  : ListView.builder(
                      itemCount: _courses.length,
                      itemBuilder: (ctx, i) {
                        final c = _courses[i];
                        return _CourseTile(
                          course: c,
                          count: _countByCourse[c.id] ?? 0,
                          countLabel: isAdmin ? 'total' : 'registered',
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    CourseDetailScreen(courseId: c.id),
                              ),
                            );
                            _load();
                          },
                        );
                      },
                    ),
            ),
    );
  }
}

class _CourseTile extends StatelessWidget {
  final Course course;
  final int count;
  final String countLabel;
  final VoidCallback onTap;

  const _CourseTile({
    required this.course,
    required this.count,
    required this.countLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd();
    final status = course.statusAt(DateTime.now());
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(child: Text(course.title.isNotEmpty
            ? course.title.characters.first.toUpperCase() : '?')),
        title: Text(course.title),
        subtitle: Text(
          '${df.format(course.startDate)} – ${df.format(course.endDate)}\n'
          '${status.name.toUpperCase()}',
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('$count', style: Theme.of(context).textTheme.titleLarge),
            Text(countLabel, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Add temporary entrypoint for manual verification**

Edit `lib/main.dart` — add an import:
```dart
import 'screens/courses_list_screen.dart';
```
Then add a route (or temporarily replace `home:` to `const CoursesListScreen()`). After verifying, revert this — the permanent entrypoint is added in Task 12.

- [ ] **Step 3: Run the app and verify manually**

Run: `flutter run -d chrome`

Verify:
1. **Empty state** — log in as a madrassa user → "Short Courses" shows "No courses yet."
2. **Admin view shows FAB** — log in as admin → "+ New Course" FAB is visible (tapping it will error until Task 8 ships; that's expected).
3. **Madrassa user has no FAB** — confirm no FAB.
4. **Loading shows spinner** — refresh; spinner appears briefly before the empty state renders.

Revert the temporary `home:` change in `lib/main.dart` before committing.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/courses_list_screen.dart
git commit -m "feat(courses): list screen with role-based view"
```

---

## Task 8: `add_edit_course_screen.dart` (admin only)

**Files:**
- Create: `lib/screens/add_edit_course_screen.dart`
- Modify: `lib/services/firebase_storage_service.dart` (add `uploadCoursePoster`)

- [ ] **Step 1: Add poster upload helper to `FirebaseStorageService`**

First, read the existing file to find the FirebaseStorage instance variable name and any existing imports:
```bash
cat lib/services/firebase_storage_service.dart
```
Note the field name used to hold the `FirebaseStorage` instance (likely `_storage` or `_firebaseStorage`). The snippet below assumes `_storage` — adjust if your file uses a different name.

At the end of the `FirebaseStorageService` class (before the final `}`), append:
```dart
  /// Upload poster for a course; returns the public download URL on success,
  /// null on failure (caller falls back to a placeholder).
  Future<String?> uploadCoursePoster(String courseId, XFile file) async {
    try {
      final ref = _storage.ref('course_posters/$courseId.jpg');
      final bytes = await file.readAsBytes();
      await ref.putData(bytes);
      return await ref.getDownloadURL();
    } catch (e) {
      print('Error uploading course poster: $e');
      return null;
    }
  }
```

If the file doesn't already import `image_picker`, add at the top:
```dart
import 'package:image_picker/image_picker.dart';
```

- [ ] **Step 2: Create the screen**

Create `lib/screens/add_edit_course_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/mosque.dart';
import '../services/firebase_service.dart';
import '../services/firebase_storage_service.dart';

class AddEditCourseScreen extends StatefulWidget {
  final Course? existing;
  const AddEditCourseScreen({super.key, this.existing});

  @override
  State<AddEditCourseScreen> createState() => _AddEditCourseScreenState();
}

class _AddEditCourseScreenState extends State<AddEditCourseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _service = FirebaseService();
  final _storage = FirebaseStorageService();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  DateTime? _start;
  DateTime? _end;
  List<Mosque> _mosques = const [];
  final Set<String> _selectedMosqueIds = {};
  String? _posterUrl;
  XFile? _pendingPoster;
  bool _saving = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    if (e != null) {
      _titleCtrl.text = e.title;
      _descCtrl.text = e.description;
      _start = e.startDate;
      _end = e.endDate;
      _selectedMosqueIds.addAll(e.assignedMosqueIds);
      _posterUrl = e.posterUrl;
    }
    _loadMosques();
  }

  Future<void> _loadMosques() async {
    final list = await _service.getMosques();
    if (!mounted) return;
    setState(() {
      _mosques = list;
      _loading = false;
    });
  }

  Future<void> _pickDate({required bool start}) async {
    final initial = (start ? _start : _end) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      if (start) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = picked;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickPoster() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery);
    if (file == null) return;
    setState(() => _pendingPoster = file);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_start == null || _end == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick start and end dates')),
      );
      return;
    }
    if (_end!.isBefore(_start!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be on or after start')),
      );
      return;
    }
    setState(() => _saving = true);

    try {
      final isNew = widget.existing == null;
      final course = Course(
        id: widget.existing?.id ?? '',
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        posterUrl: _posterUrl,
        startDate: _start!,
        endDate: _end!,
        assignedMosqueIds: _selectedMosqueIds.toList(),
      );

      String courseId;
      if (isNew) {
        courseId = await _service.addCourse(course);
      } else {
        courseId = widget.existing!.id;
        await _service.updateCourse(courseId, course);
      }

      if (_pendingPoster != null) {
        final url = await _storage.uploadCoursePoster(courseId, _pendingPoster!);
        if (url != null) {
          await _service.updateCourse(
            courseId,
            course.copyWith(posterUrl: url),
          );
        } else if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Poster upload failed; saved without poster')),
          );
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Save failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'New Course' : 'Edit Course'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  TextFormField(
                    controller: _titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(labelText: 'Description'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Description is required' : null,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today),
                          label: Text(_start == null
                              ? 'Start date' : df.format(_start!)),
                          onPressed: () => _pickDate(start: true),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.event),
                          label: Text(_end == null
                              ? 'End date' : df.format(_end!)),
                          onPressed: () => _pickDate(start: false),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Text('Poster: '),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_pendingPoster?.name
                            ?? _posterUrl
                            ?? 'No poster selected',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.image),
                        label: const Text('Pick'),
                        onPressed: _pickPoster,
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  Text('Assigned Madrassas',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _mosques.map((m) {
                      final selected = _selectedMosqueIds.contains(m.id);
                      return FilterChip(
                        label: Text(m.name),
                        selected: selected,
                        onSelected: (v) {
                          setState(() {
                            if (v) {
                              _selectedMosqueIds.add(m.id);
                            } else {
                              _selectedMosqueIds.remove(m.id);
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 18, width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(widget.existing == null ? 'Create' : 'Save'),
                  ),
                ],
              ),
            ),
    );
  }
}
```

- [ ] **Step 3: Run the app and verify manually**

Run: `flutter run -d chrome`

As admin user:
1. Tap "+ New Course" FAB on courses list.
2. Try to save with title empty → see validation error.
3. Fill title, description, pick start + end (end before start should be rejected).
4. Select at least one madrassa chip.
5. (Optional) Pick a poster image.
6. Tap Create → should return to list and show the new course.
7. Refresh and confirm the course persists.

If poster upload silently fails, you should see a snackbar. The course should still be created.

- [ ] **Step 4: Commit**

```bash
git add lib/screens/add_edit_course_screen.dart lib/services/firebase_storage_service.dart
git commit -m "feat(courses): admin add/edit course screen with poster + mosque assignment"
```

---

## Task 9: `course_detail_screen.dart`

**Files:**
- Create: `lib/screens/course_detail_screen.dart`

- [ ] **Step 1: Create the screen**

Create `lib/screens/course_detail_screen.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../models/course_registration.dart';
import '../models/mosque.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';
import 'add_edit_course_screen.dart';
import 'course_registration_screen.dart';

class CourseDetailScreen extends StatefulWidget {
  final String courseId;
  const CourseDetailScreen({super.key, required this.courseId});

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  UserModel? _user;
  Course? _course;
  List<CourseRegistration> _regs = const [];
  List<Mosque> _mosques = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await _auth.getCurrentUserModel();
    final isAdmin = user?.isAdmin ?? false;
    final course = await _service.getCourseById(widget.courseId);
    final regs = await _service.getRegistrations(
      courseId: widget.courseId,
      mosqueId: isAdmin ? null : user?.mosqueId,
    );
    final mosques = isAdmin ? await _service.getMosques() : const <Mosque>[];
    if (!mounted) return;
    setState(() {
      _user = user;
      _course = course;
      _regs = regs;
      _mosques = mosques;
      _loading = false;
    });
  }

  Future<void> _deleteRegistration(CourseRegistration r) async {
    final isAdmin = _user?.isAdmin ?? false;
    final ownsIt = r.mosqueId == _user?.mosqueId;
    if (!isAdmin && !ownsIt) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove registration?'),
        content: Text('Remove ${r.name} from this course?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true) return;
    await _service.deleteRegistration(r.id);
    _load();
  }

  Future<void> _deleteCourse() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this course?'),
        content: const Text(
            'This deletes the course and all its registrations. Cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await _service.deleteCourse(widget.courseId);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _editCourse() async {
    if (_course == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AddEditCourseScreen(existing: _course)),
    );
    if (updated == true) _load();
  }

  Future<void> _openRegistration() async {
    if (_course == null) return;
    final added = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => CourseRegistrationScreen(course: _course!)),
    );
    if (added == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final course = _course;
    if (course == null) {
      return const Scaffold(body: Center(child: Text('Course not found')));
    }
    final isAdmin = _user?.isAdmin ?? false;
    final status = course.statusAt(DateTime.now());
    final df = DateFormat.yMMMd();
    return Scaffold(
      appBar: AppBar(
        title: Text(course.title),
        actions: isAdmin ? [
          IconButton(icon: const Icon(Icons.edit), onPressed: _editCourse),
          IconButton(icon: const Icon(Icons.delete), onPressed: _deleteCourse),
        ] : null,
      ),
      floatingActionButton: (!isAdmin && status != CourseStatus.ended)
          ? FloatingActionButton.extended(
              icon: const Icon(Icons.person_add),
              label: const Text('Register'),
              onPressed: _openRegistration,
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: [
            if (course.posterUrl != null)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(course.posterUrl!, fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image, size: 48),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(course.title,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text('${df.format(course.startDate)} – '
                      '${df.format(course.endDate)} · ${status.name.toUpperCase()}',
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: 12),
                  Text(course.description),
                  const SizedBox(height: 16),
                  Text('Registrations: ${_regs.length}',
                      style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
            const Divider(),
            if (isAdmin) ..._buildAdminGrouped(course) else ..._buildMadrassaFlat(),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAdminGrouped(Course course) {
    final byMosque = <String, List<CourseRegistration>>{};
    for (final r in _regs) {
      byMosque.putIfAbsent(r.mosqueId, () => []).add(r);
    }
    if (byMosque.isEmpty) {
      return [const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No registrations yet.'),
      )];
    }
    return byMosque.entries.map((entry) {
      final mosque = _mosques.firstWhere(
        (m) => m.id == entry.key,
        orElse: () => Mosque(
          id: entry.key, name: '(unknown)', established: '',
          address: '', area: '', foundingMembers: const [], departments: const [],
        ),
      );
      final isUnassigned = !course.assignedMosqueIds.contains(entry.key);
      return ExpansionTile(
        title: Row(children: [
          Expanded(child: Text(mosque.name)),
          if (isUnassigned)
            const Padding(
              padding: EdgeInsets.only(left: 4),
              child: Chip(label: Text('unassigned'),
                  visualDensity: VisualDensity.compact),
            ),
          const SizedBox(width: 8),
          Text('${entry.value.length}'),
        ]),
        children: entry.value.map((r) => _registrantTile(r)).toList(),
      );
    }).toList();
  }

  List<Widget> _buildMadrassaFlat() {
    if (_regs.isEmpty) {
      return [const Padding(
        padding: EdgeInsets.all(16),
        child: Text('No registrations yet. Tap Register to add one.'),
      )];
    }
    return _regs.map(_registrantTile).toList();
  }

  Widget _registrantTile(CourseRegistration r) {
    final isAdmin = _user?.isAdmin ?? false;
    final ownsIt = r.mosqueId == _user?.mosqueId;
    return ListTile(
      title: Text(r.name + (r.isExistingStudent ? '' : ' (ad-hoc)')),
      subtitle: Text([
        if (r.fatherName != null) 'Father: ${r.fatherName}',
        if (r.contactNumber != null) 'Contact: ${r.contactNumber}',
      ].join(' · ')),
      trailing: (isAdmin || ownsIt)
          ? IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _deleteRegistration(r),
            )
          : null,
    );
  }
}
```

- [ ] **Step 2: Manual verification**

Run: `flutter run -d chrome`

Verify:
1. Open a course from the list as a **madrassa user**: see flat list of own registrations, "Register" FAB visible if course is active or upcoming.
2. Open the same course as **admin**: see registrations grouped by madrassa with counts; edit/delete icons in app bar.
3. Tap delete on a registration row → confirmation → row disappears.
4. (Admin) Tap edit → opens add/edit screen pre-filled. Save → returns and reflects changes.
5. (Admin) Tap delete on the course → confirmation → returns to the list, course gone.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/course_detail_screen.dart
git commit -m "feat(courses): course detail with admin grouped + madrassa flat rosters"
```

---

## Task 10: `course_registration_screen.dart`

**Files:**
- Create: `lib/screens/course_registration_screen.dart`

- [ ] **Step 1: Create the screen**

Create `lib/screens/course_registration_screen.dart`:
```dart
import 'package:flutter/material.dart';
import '../models/course.dart';
import '../models/course_registration.dart';
import '../models/mosque.dart';
import '../models/student.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firebase_service.dart';

enum _Mode { existing, newPerson }

class CourseRegistrationScreen extends StatefulWidget {
  final Course course;
  const CourseRegistrationScreen({super.key, required this.course});

  @override
  State<CourseRegistrationScreen> createState() =>
      _CourseRegistrationScreenState();
}

class _CourseRegistrationScreenState extends State<CourseRegistrationScreen> {
  final _service = FirebaseService();
  final _auth = AuthService();
  final _formKey = GlobalKey<FormState>();

  UserModel? _user;
  _Mode _mode = _Mode.existing;
  List<Mosque> _mosques = const [];
  String? _selectedMosqueId; // admin only
  List<Student> _students = const [];
  Student? _selectedStudent;

  final _nameCtrl = TextEditingController();
  final _fatherCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final user = await _auth.getCurrentUserModel();
    final isAdmin = user?.isAdmin ?? false;
    final mosques = isAdmin ? await _service.getMosques() : const <Mosque>[];
    final mosqueId = isAdmin ? null : user?.mosqueId;
    final students = mosqueId == null
        ? const <Student>[]
        : await _service.getStudents(mosqueId: mosqueId);
    if (!mounted) return;
    setState(() {
      _user = user;
      _mosques = mosques;
      _students = students;
      _loading = false;
    });
  }

  Future<void> _loadStudentsForAdminMosque(String mosqueId) async {
    final students = await _service.getStudents(mosqueId: mosqueId);
    if (!mounted) return;
    setState(() {
      _students = students;
      _selectedStudent = null;
    });
  }

  void _onSelectStudent(Student? s) {
    setState(() {
      _selectedStudent = s;
      if (s != null) {
        _nameCtrl.text = s.name;
        _fatherCtrl.text = s.fatherName;
        _contactCtrl.text = s.contactNumber ?? '';
      }
    });
  }

  Future<void> _submit() async {
    final isAdmin = _user?.isAdmin ?? false;
    final status = widget.course.statusAt(DateTime.now());
    if (status == CourseStatus.ended) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Registrations are closed for this course')),
      );
      return;
    }

    final targetMosqueId = isAdmin ? _selectedMosqueId : _user?.mosqueId;
    if (targetMosqueId == null || targetMosqueId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a madrassa first')),
      );
      return;
    }
    if (_mode == _Mode.existing && _selectedStudent == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pick a student or switch to "New person"')),
      );
      return;
    }
    if (_mode == _Mode.newPerson && !_formKey.currentState!.validate()) return;

    setState(() => _saving = true);
    try {
      final reg = CourseRegistration(
        id: '',
        courseId: widget.course.id,
        mosqueId: targetMosqueId,
        studentId: _mode == _Mode.existing ? _selectedStudent!.id : null,
        name: _mode == _Mode.existing ? _selectedStudent!.name
            : _nameCtrl.text.trim(),
        fatherName: _mode == _Mode.existing ? _selectedStudent!.fatherName
            : (_fatherCtrl.text.trim().isEmpty ? null : _fatherCtrl.text.trim()),
        contactNumber: _mode == _Mode.existing ? _selectedStudent!.contactNumber
            : (_contactCtrl.text.trim().isEmpty ? null : _contactCtrl.text.trim()),
        registeredBy: _user!.id,
      );
      await _service.addRegistration(reg);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DuplicateRegistrationException catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This student is already registered.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Registration failed: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _user?.isAdmin ?? false;
    return Scaffold(
      appBar: AppBar(title: Text('Register · ${widget.course.title}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (isAdmin) ...[
                    DropdownButtonFormField<String>(
                      value: _selectedMosqueId,
                      decoration: const InputDecoration(labelText: 'Madrassa'),
                      items: _mosques
                          .map((m) => DropdownMenuItem(
                                value: m.id, child: Text(m.name),
                              ))
                          .toList(),
                      onChanged: (v) {
                        setState(() => _selectedMosqueId = v);
                        if (v != null) _loadStudentsForAdminMosque(v);
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  SegmentedButton<_Mode>(
                    segments: const [
                      ButtonSegment(value: _Mode.existing,
                          label: Text('Existing student')),
                      ButtonSegment(value: _Mode.newPerson,
                          label: Text('New person')),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (s) => setState(() => _mode = s.first),
                  ),
                  const SizedBox(height: 16),
                  if (_mode == _Mode.existing) ...[
                    DropdownButtonFormField<Student>(
                      value: _selectedStudent,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Student'),
                      items: _students
                          .map((s) => DropdownMenuItem(
                                value: s, child: Text('${s.name} (${s.admissionNumber})'),
                              ))
                          .toList(),
                      onChanged: _onSelectStudent,
                    ),
                    if (_selectedStudent != null) ...[
                      const SizedBox(height: 12),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Name: ${_selectedStudent!.name}'),
                              Text('Father: ${_selectedStudent!.fatherName}'),
                              if (_selectedStudent!.contactNumber != null)
                                Text('Contact: ${_selectedStudent!.contactNumber}'),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ] else ...[
                    TextFormField(
                      controller: _nameCtrl,
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Name is required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _fatherCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Father\'s name'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _contactCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Contact number'),
                      keyboardType: TextInputType.phone,
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            height: 18, width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Submit'),
                  ),
                ],
              ),
            ),
    );
  }
}
```

- [ ] **Step 2: Manual verification**

Run: `flutter run -d chrome`

As a madrassa user with at least one student in your madrassa, open a course → Register:
1. **Existing-student path:** dropdown lists your madrassa's students; selecting fills the preview card; Submit → returns to detail, registrant appears.
2. **New-person path:** toggle to "New person"; name validation; Submit → registrant appears with `(ad-hoc)` label.
3. **Duplicate prevention:** try to register the same student again → snackbar "already registered".
4. **Ended course:** if the course's `endDate` is in the past, Submit shows a "closed" snackbar.

As admin:
5. Madrassa dropdown is required; students dropdown populates after picking a madrassa.

- [ ] **Step 3: Commit**

```bash
git add lib/screens/course_registration_screen.dart
git commit -m "feat(courses): registration screen with existing/new toggle + admin mosque pick"
```

---

## Task 11: `assigned_courses_strip.dart` widget

**Files:**
- Create: `lib/widgets/assigned_courses_strip.dart`

- [ ] **Step 1: Create the widget**

Create `lib/widgets/assigned_courses_strip.dart`:
```dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/course.dart';
import '../screens/course_detail_screen.dart';
import '../services/firebase_service.dart';

class AssignedCoursesStrip extends StatefulWidget {
  /// If null, treats the viewer as admin (all courses, total counts).
  /// Otherwise, only courses assigned to this mosque and per-mosque counts.
  final String? mosqueId;

  const AssignedCoursesStrip({super.key, required this.mosqueId});

  @override
  State<AssignedCoursesStrip> createState() => _AssignedCoursesStripState();
}

class _AssignedCoursesStripState extends State<AssignedCoursesStrip> {
  final _service = FirebaseService();
  List<Course> _courses = const [];
  final Map<String, int> _counts = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AssignedCoursesStrip old) {
    super.didUpdateWidget(old);
    if (old.mosqueId != widget.mosqueId) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final all = await _service.getCourses(mosqueId: widget.mosqueId);
    final visible = all
        .where((c) => c.statusAt(now) != CourseStatus.ended)
        .toList();
    final counts = <String, int>{};
    for (final c in visible) {
      counts[c.id] = await _service.getRegistrationCount(
        courseId: c.id, mosqueId: widget.mosqueId,
      );
    }
    if (!mounted) return;
    setState(() {
      _courses = visible;
      _counts
        ..clear()
        ..addAll(counts);
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 180, child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_courses.isEmpty) return const SizedBox.shrink();
    return SizedBox(
      height: 220,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _courses.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (ctx, i) {
          final c = _courses[i];
          return _PosterCard(
            course: c,
            count: _counts[c.id] ?? 0,
            countLabel: widget.mosqueId == null ? 'total' : 'registered',
            onTap: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CourseDetailScreen(courseId: c.id),
                ),
              );
              _load();
            },
          );
        },
      ),
    );
  }
}

class _PosterCard extends StatelessWidget {
  final Course course;
  final int count;
  final String countLabel;
  final VoidCallback onTap;

  const _PosterCard({
    required this.course,
    required this.count,
    required this.countLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat.MMMd();
    return SizedBox(
      width: 220,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: course.posterUrl != null
                    ? Image.network(course.posterUrl!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade300,
                          child: const Icon(Icons.image_not_supported),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade300,
                        child: const Icon(Icons.school, size: 48),
                      ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(course.title, maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall),
                    Text('${df.format(course.startDate)} – '
                        '${df.format(course.endDate)}',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text('$count $countLabel',
                        style: Theme.of(context).textTheme.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Commit**

(Widget will be exercised via dashboards in Task 12.)
```bash
git add lib/widgets/assigned_courses_strip.dart
git commit -m "feat(courses): assigned courses dashboard strip widget"
```

---

## Task 12: Wire into dashboards + navigation tile

**Files:**
- Modify: `lib/screens/personal_dashboard_screen.dart`
- Modify: `lib/screens/central_dashboard_screen.dart`

- [ ] **Step 1: Read both dashboards to find the right insertion points**

Run: `cat lib/screens/personal_dashboard_screen.dart`
Look for the `Column` or grid that hosts the feature tiles (Students, Faculty, etc.) and a place to insert the courses strip near the top.

Run: `cat lib/screens/central_dashboard_screen.dart`
Same — find the tile grid.

- [ ] **Step 2: Patch `personal_dashboard_screen.dart`**

Add the imports:
```dart
import '../widgets/assigned_courses_strip.dart';
import 'courses_list_screen.dart';
```

Inside the body's `SingleChildScrollView` → `Column`, **at the top of the children list** (above existing content), add:
```dart
if (_currentUser?.mosqueId != null) ...[
  Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    child: Text('Active Short Courses',
        style: Theme.of(context).textTheme.titleMedium),
  ),
  AssignedCoursesStrip(mosqueId: _currentUser!.mosqueId),
],
```

Then add a feature tile alongside existing ones. Wrap the tile in a `GestureDetector` so the existing `FeatureCard` doesn't need modification (`FeatureCard` currently shows a "coming soon" snackbar on its internal tap; the `GestureDetector` overrides that since `FeatureCard`'s `InkWell` won't receive the gesture once a parent claims it — but to be safe, the cleanest version is the snippet below using a `Stack` with an `IgnorePointer`):
```dart
GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTap: () => Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const CoursesListScreen()),
  ),
  child: const IgnorePointer(
    child: FeatureCard(
      icon: Icons.school_outlined,
      title: 'Short Courses',
      subtitle: 'View and register',
      color: Colors.deepPurple,
    ),
  ),
),
```
Place it next to existing feature tiles in the same `Wrap`, `GridView`, or `Column` that hosts them — see what the surrounding code uses.

- [ ] **Step 3: Patch `central_dashboard_screen.dart`**

Add the same imports. Insert the strip near the top of the dashboard body:
```dart
Padding(
  padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
  child: Text('Active Short Courses (all)',
      style: Theme.of(context).textTheme.titleMedium),
),
const AssignedCoursesStrip(mosqueId: null),
```

And add a navigation tile in the same way as for the personal dashboard, pointing to `CoursesListScreen`.

- [ ] **Step 4: Manual verification**

Run: `flutter run -d chrome`

As madrassa user:
1. Dashboard shows "Active Short Courses" header and a horizontal strip with posters for assigned courses (only).
2. Tap a poster → course detail.
3. Find "Short Courses" tile in the feature grid → tap → list screen.

As admin:
4. Dashboard shows "Active Short Courses (all)" with strip listing every active/upcoming course.
5. Tap → detail; tile → list screen.

If poster image fails to load (broken URL), card shows the placeholder icon; no crash.

- [ ] **Step 5: Commit**

```bash
git add lib/screens/personal_dashboard_screen.dart lib/screens/central_dashboard_screen.dart
git commit -m "feat(courses): integrate dashboard strip + Short Courses tile"
```

---

## Task 13: Final end-to-end verification

This task has no code changes — it's the explicit gate before claiming "done".

- [ ] **Step 1: Run all automated tests**

Run: `flutter test`
Expected: all tests pass (5 from courses service, 5 from registrations service, 3 from Course model, 3 from CourseRegistration model, plus the existing CNIC formatter test).

- [ ] **Step 2: Static analysis**

Run: `flutter analyze`
Expected: no new errors. Pre-existing warnings unrelated to this work may remain.

- [ ] **Step 3: End-to-end manual smoke (Chrome)**

Run: `flutter run -d chrome`

Run through the **admin flow:**
1. Log in as admin.
2. Open Short Courses → "+ New Course" → fill all fields → assign to two madrassas → save.
3. Course appears in the list with `0 total`.
4. Open the new course → see it has no registrations.

**Madrassa flow** (log in as a madrassa user in one of the two assigned mosques):
5. Dashboard strip shows the course.
6. Open it → tap Register → "Existing student" → pick one → submit. Roster shows 1.
7. Register again with the same student → snackbar "already registered".
8. Switch to "New person" → name only → submit. Roster shows 2; row marked `(ad-hoc)`.
9. Delete one row → confirmation → roster shows 1.

**Admin drill-down:**
10. Back to admin → open the course → see groups per madrassa with counts. Total at top reflects the sum.

**Cascade delete:**
11. As admin → delete the course → returns to list. Verify in Firebase console (or another quick query) that `course_registrations` for that `courseId` are gone.

**Ended course:**
12. As admin → create a second course with `endDate` already in the past → assign to a madrassa.
13. As that madrassa user → open it → Register button still visible, but Submit yields "registrations are closed".

- [ ] **Step 4: If anything fails**

Do **not** claim the work is complete. Open a follow-up task: write down the failing scenario and what changed, and either fix forward in a new commit or back out the offending task.

- [ ] **Step 5: Final commit (if any fixes)**

If you discovered any issues and fixed them, commit each fix with an explicit message tying it to the test case it addresses.

---

## File inventory summary

**Created:**
- `lib/models/course.dart`
- `lib/models/course_registration.dart`
- `lib/screens/courses_list_screen.dart`
- `lib/screens/add_edit_course_screen.dart`
- `lib/screens/course_detail_screen.dart`
- `lib/screens/course_registration_screen.dart`
- `lib/widgets/assigned_courses_strip.dart`
- `firestore.rules`
- `test/models/course_test.dart`
- `test/models/course_registration_test.dart`
- `test/services/courses_service_test.dart`
- `test/services/registrations_service_test.dart`

**Modified:**
- `pubspec.yaml` (add `fake_cloud_firestore`)
- `lib/services/firebase_service.dart` (add course + registration methods, `forTesting` ctor, `DuplicateRegistrationException`)
- `lib/services/firebase_storage_service.dart` (add `uploadCoursePoster`)
- `lib/screens/personal_dashboard_screen.dart` (strip + nav tile)
- `lib/screens/central_dashboard_screen.dart` (strip + nav tile)
- `firebase.json` (register `firestore.rules` if not already)
