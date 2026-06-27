import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../models/mosque.dart';
import '../models/faculty.dart';
import '../models/student.dart';
import '../models/department.dart';
import '../models/course.dart';
import '../models/course_registration.dart';
import '../models/attendance_record.dart';

class FirebaseService {
  final FirebaseFirestore _firestore;

  FirebaseService() : _firestore = FirebaseFirestore.instance;

  /// Test-only: inject a fake Firestore.
  @visibleForTesting
  FirebaseService.forTesting(FirebaseFirestore firestore)
      : _firestore = firestore;

  // Mosque/Madrassa Operations
  Future<List<Mosque>> getMosques() async {
    try {
      final snapshot = await _firestore.collection('mosques').get();
      return snapshot.docs.map((doc) => _mosqueFromFirestore(doc)).toList();
    } catch (e) {
      print('Error getting mosques: $e');
      return [];
    }
  }

  Future<Mosque?> getMosqueById(String id) async {
    try {
      final doc = await _firestore.collection('mosques').doc(id).get();
      if (doc.exists) {
        return _mosqueFromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting mosque: $e');
      return null;
    }
  }

  Future<String> addMosque(Mosque mosque) async {
    try {
      final docRef = await _firestore.collection('mosques').add(_mosqueToFirestore(mosque));
      return docRef.id;
    } catch (e) {
      print('Error adding mosque: $e');
      rethrow;
    }
  }

  Future<void> updateMosque(String id, Mosque mosque) async {
    try {
      final data = _mosqueToFirestore(mosque);
      // Remove createdAt on update to preserve original creation time
      data.remove('createdAt');
      await _firestore.collection('mosques').doc(id).update(data);
    } catch (e) {
      print('Error updating mosque: $e');
      rethrow;
    }
  }

  Future<void> deleteMosque(String id) async {
    try {
      await _firestore.collection('mosques').doc(id).delete();
    } catch (e) {
      print('Error deleting mosque: $e');
      rethrow;
    }
  }

  // Department Operations (dynamic departments; 5 defaults shown in UI)
  /// Returns 5 default departments + all from Firestore (for dropdowns everywhere).
  Future<List<Department>> getAllDepartments() async {
    final dynamicList = await getDepartments();
    return [...Department.defaultDepartments, ...dynamicList];
  }

  Future<List<Department>> getDepartments() async {
    try {
      final snapshot = await _firestore.collection('departments').get();
      final list = snapshot.docs
          .map((doc) => Department.fromMap(doc.id, doc.data()))
          .toList();
      list.sort((a, b) => a.nameEn.compareTo(b.nameEn));
      return list;
    } catch (e) {
      print('Error getting departments: $e');
      return [];
    }
  }

  Future<String> addDepartment(Department department) async {
    try {
      final docRef = await _firestore.collection('departments').add(department.toMap());
      return docRef.id;
    } catch (e) {
      print('Error adding department: $e');
      rethrow;
    }
  }

  Future<void> updateDepartment(String id, Department department) async {
    try {
      await _firestore.collection('departments').doc(id).update(department.toMap());
    } catch (e) {
      print('Error updating department: $e');
      rethrow;
    }
  }

  Future<void> deleteDepartment(String id) async {
    try {
      await _firestore.collection('departments').doc(id).delete();
    } catch (e) {
      print('Error deleting department: $e');
      rethrow;
    }
  }

  // Faculty Operations
  Future<List<Faculty>> getFaculty({String? mosqueId, String? type}) async {
    try {
      Query query = _firestore.collection('faculty');
      
      if (mosqueId != null) {
        query = query.where('mosqueId', isEqualTo: mosqueId);
      }
      
      if (type != null) {
        query = query.where('type', isEqualTo: type);
      }
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) => _facultyFromFirestore(doc)).toList();
    } catch (e) {
      print('Error getting faculty: $e');
      return [];
    }
  }

  Future<Faculty?> getFacultyById(String id) async {
    try {
      final doc = await _firestore.collection('faculty').doc(id).get();
      if (doc.exists) {
        return _facultyFromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting faculty: $e');
      return null;
    }
  }

  Future<String> addFaculty(Faculty faculty) async {
    try {
      final docRef = await _firestore.collection('faculty').add(_facultyToFirestore(faculty));
      return docRef.id;
    } catch (e) {
      print('Error adding faculty: $e');
      rethrow;
    }
  }

  Future<void> updateFaculty(String id, Faculty faculty) async {
    try {
      final data = _facultyToFirestore(faculty);
      // Remove createdAt on update to preserve original creation time
      data.remove('createdAt');
      // Clean up legacy singular `department` field on records written before
      // the multi-department migration. Harmless no-op on records that never had it.
      data['department'] = FieldValue.delete();
      await _firestore.collection('faculty').doc(id).update(data);
    } catch (e) {
      print('Error updating faculty: $e');
      rethrow;
    }
  }

  Future<void> deleteFaculty(String id) async {
    try {
      await _firestore.collection('faculty').doc(id).delete();
    } catch (e) {
      print('Error deleting faculty: $e');
      rethrow;
    }
  }

  // Student Operations
  Future<List<Student>> getStudents({
    String? mosqueId,
    String? department,
    String? classSection,
    String? gender,
    bool? isPresent,
  }) async {
    try {
      Query query = _firestore.collection('students');
      
      if (mosqueId != null) {
        query = query.where('mosqueId', isEqualTo: mosqueId);
      }
      
      if (department != null) {
        query = query.where('department', isEqualTo: department);
      }
      
      if (classSection != null) {
        query = query.where('classSection', isEqualTo: classSection);
      }
      
      if (gender != null) {
        query = query.where('gender', isEqualTo: gender);
      }
      
      if (isPresent != null) {
        query = query.where('isPresent', isEqualTo: isPresent);
      }
      
      final snapshot = await query.get();
      return snapshot.docs.map((doc) => _studentFromFirestore(doc)).toList();
    } catch (e) {
      print('Error getting students: $e');
      return [];
    }
  }

  Future<Student?> getStudentById(String id) async {
    try {
      final doc = await _firestore.collection('students').doc(id).get();
      if (doc.exists) {
        return _studentFromFirestore(doc);
      }
      return null;
    } catch (e) {
      print('Error getting student: $e');
      return null;
    }
  }

  Future<String> addStudent(Student student) async {
    try {
      final docRef = await _firestore.collection('students').add(_studentToFirestore(student));
      return docRef.id;
    } catch (e) {
      print('Error adding student: $e');
      rethrow;
    }
  }

  Future<void> updateStudent(String id, Student student) async {
    try {
      await _firestore.collection('students').doc(id).update(_studentToFirestore(student));
    } catch (e) {
      print('Error updating student: $e');
      rethrow;
    }
  }

  Future<void> deleteStudent(String id) async {
    try {
      await _firestore.collection('students').doc(id).delete();
    } catch (e) {
      print('Error deleting student: $e');
      rethrow;
    }
  }

  // Attendance Operations
  Future<void> markAttendance(String studentId, bool isPresent) async {
    try {
      await _firestore.collection('students').doc(studentId).update({
        'isPresent': isPresent,
        'lastAttendanceDate': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error marking attendance: $e');
      rethrow;
    }
  }

  // -------------------------------------------------------------------------
  // Daily Attendance Operations (per-day records in `attendance_records`)
  // -------------------------------------------------------------------------

  /// Upsert one student's attendance for [date]. Composite doc id keyed by
  /// student + date means a second call for the same day overwrites the first.
  Future<void> markStudentAttendanceForDate({
    required String studentId,
    required String mosqueId,
    required DateTime date,
    required bool isPresent,
    required String markedBy,
  }) async {
    final id = AttendanceRecord.idFor(studentId, date);
    final record = AttendanceRecord(
      id: id,
      studentId: studentId,
      mosqueId: mosqueId,
      date: date,
      isPresent: isPresent,
      markedBy: markedBy,
    );
    await _firestore
        .collection('attendance_records')
        .doc(id)
        .set(record.toMap());
    // Keep the cached "today" flag on the student doc in sync for the
    // dashboard's current-day reads.
    final today = DateTime.now();
    final sameDay = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    if (sameDay) {
      await _firestore.collection('students').doc(studentId).update({
        'isPresent': isPresent,
        'lastAttendanceDate': FieldValue.serverTimestamp(),
      });
    }
  }

  /// All attendance records for a given mosque on a given date.
  Future<List<AttendanceRecord>> getAttendanceForDate({
    required String mosqueId,
    required DateTime date,
  }) async {
    try {
      final snap = await _firestore
          .collection('attendance_records')
          .where('mosqueId', isEqualTo: mosqueId)
          .where('dateKey', isEqualTo: AttendanceRecord.dateKey(date))
          .get();
      return snap.docs
          .map((d) => AttendanceRecord.fromMap(d.id, d.data()))
          .toList();
    } catch (e) {
      print('Error getting attendance for date: $e');
      return [];
    }
  }

  /// Bulk mark — used by the daily attendance screen on save.
  Future<void> markBulkAttendanceForDate({
    required String mosqueId,
    required DateTime date,
    required Map<String, bool> studentToPresent,
    required String markedBy,
  }) async {
    if (studentToPresent.isEmpty) return;
    final batch = _firestore.batch();
    studentToPresent.forEach((studentId, isPresent) {
      final id = AttendanceRecord.idFor(studentId, date);
      final ref = _firestore.collection('attendance_records').doc(id);
      batch.set(
        ref,
        AttendanceRecord(
          id: id,
          studentId: studentId,
          mosqueId: mosqueId,
          date: date,
          isPresent: isPresent,
          markedBy: markedBy,
        ).toMap(),
      );
    });
    await batch.commit();
    // Update the cached today flag on every student doc if marking today.
    final today = DateTime.now();
    final sameDay = date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;
    if (sameDay) {
      final cacheBatch = _firestore.batch();
      studentToPresent.forEach((studentId, isPresent) {
        cacheBatch.update(
          _firestore.collection('students').doc(studentId),
          {
            'isPresent': isPresent,
            'lastAttendanceDate': FieldValue.serverTimestamp(),
          },
        );
      });
      await cacheBatch.commit();
    }
  }

  Future<void> markBulkAttendance(Map<String, bool> attendanceMap) async {
    try {
      final batch = _firestore.batch();
      attendanceMap.forEach((studentId, isPresent) {
        final docRef = _firestore.collection('students').doc(studentId);
        batch.update(docRef, {
          'isPresent': isPresent,
          'lastAttendanceDate': FieldValue.serverTimestamp(),
        });
      });
      await batch.commit();
    } catch (e) {
      print('Error marking bulk attendance: $e');
      rethrow;
    }
  }

  // Helper Methods - Mosque
  Mosque _mosqueFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Mosque(
      id: doc.id,
      name: data['name'] ?? '',
      established: data['established'] ?? '',
      address: data['address'] ?? '',
      area: data['area'] ?? '',
      foundingMembers: List<String>.from(data['foundingMembers'] ?? []),
      departments: List<String>.from(data['departments'] ?? []),
      imageUrl: data['imageUrl'],
    );
  }

  Map<String, dynamic> _mosqueToFirestore(Mosque mosque) {
    return {
      'name': mosque.name,
      'established': mosque.established,
      'address': mosque.address,
      'area': mosque.area,
      'foundingMembers': mosque.foundingMembers,
      'departments': mosque.departments,
      'imageUrl': mosque.imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Helper Methods - Faculty
  Faculty _facultyFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final List<String> departments;
    if (data['departments'] is List) {
      departments = (data['departments'] as List).whereType<String>().toList();
    } else if (data['department'] is String && (data['department'] as String).isNotEmpty) {
      // Legacy single-string field — wrap into a list for backwards compatibility.
      departments = [data['department'] as String];
    } else {
      departments = [];
    }
    return Faculty(
      id: doc.id,
      name: data['name'] ?? '',
      fatherName: data['fatherName'] ?? '',
      idCardNumber: data['idCardNumber'] ?? '',
      departments: departments,
      grade: data['grade'] ?? '',
      type: data['type'] ?? 'teaching',
      responsibility: data['responsibility'],
      profileImageUrl: data['profileImageUrl'],
      dateOfBirth: data['dateOfBirth'] != null
          ? (data['dateOfBirth'] as Timestamp).toDate()
          : null,
      nationality: data['nationality'],
      gender: data['gender'],
      domicile: data['domicile'],
      maritalStatus: data['maritalStatus'],
      permanentAddress: data['permanentAddress'],
      mobileNumber: data['mobileNumber'],
      whatsappNumber: data['whatsappNumber'],
      mosqueId: data['mosqueId'],
    );
  }

  Map<String, dynamic> _facultyToFirestore(Faculty faculty) {
    return {
      'name': faculty.name,
      'fatherName': faculty.fatherName,
      'idCardNumber': faculty.idCardNumber,
      'departments': faculty.departments,
      'grade': faculty.grade,
      'type': faculty.type,
      'responsibility': faculty.responsibility,
      'profileImageUrl': faculty.profileImageUrl,
      'dateOfBirth': faculty.dateOfBirth != null
          ? Timestamp.fromDate(faculty.dateOfBirth!)
          : null,
      'nationality': faculty.nationality,
      'gender': faculty.gender,
      'domicile': faculty.domicile,
      'maritalStatus': faculty.maritalStatus,
      'permanentAddress': faculty.permanentAddress,
      'mobileNumber': faculty.mobileNumber,
      'whatsappNumber': faculty.whatsappNumber,
      'mosqueId': faculty.mosqueId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Helper Methods - Student
  Student _studentFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Student(
      id: doc.id,
      name: data['name'] ?? '',
      fatherName: data['fatherName'] ?? '',
      admissionNumber: data['admissionNumber'] ?? '',
      admissionDate: (data['admissionDate'] as Timestamp).toDate(),
      department: data['department'] ?? '',
      classSection: data['classSection'] ?? '',
      dateOfBirth: data['dateOfBirth'] != null
          ? (data['dateOfBirth'] as Timestamp).toDate()
          : null,
      bFormNumber: data['bFormNumber'],
      contactNumber: data['contactNumber'],
      whatsappNumber: data['whatsappNumber'],
      address: data['address'],
      distanceFromInstitution: data['distanceFromInstitution'],
      gender: data['gender'],
      halqa: data['halqa'],
      isPresent: data['isPresent'] ?? true,
      parentInfo: data['parentInfo'] != null
          ? Map<String, dynamic>.from(data['parentInfo'])
          : null,
      educationalInfo: data['educationalInfo'] != null
          ? Map<String, dynamic>.from(data['educationalInfo'])
          : null,
      status: data['status'] ?? 'active',
      mosqueId: data['mosqueId'],
    );
  }

  Map<String, dynamic> _studentToFirestore(Student student) {
    return {
      'name': student.name,
      'fatherName': student.fatherName,
      'admissionNumber': student.admissionNumber,
      'admissionDate': Timestamp.fromDate(student.admissionDate),
      'department': student.department,
      'classSection': student.classSection,
      'dateOfBirth': student.dateOfBirth != null
          ? Timestamp.fromDate(student.dateOfBirth!)
          : null,
      'bFormNumber': student.bFormNumber,
      'contactNumber': student.contactNumber,
      'whatsappNumber': student.whatsappNumber,
      'address': student.address,
      'distanceFromInstitution': student.distanceFromInstitution,
      'gender': student.gender,
      'halqa': student.halqa,
      'isPresent': student.isPresent,
      'parentInfo': student.parentInfo,
      'educationalInfo': student.educationalInfo,
      'status': student.status,
      'mosqueId': student.mosqueId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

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
    await _firestore.collection('courses').doc(id).update(data);
  }

  /// Deletes the course and all its `course_registrations` in batches.
  /// Poster image cleanup is the caller's responsibility (storage layer).
  Future<void> deleteCourse(String id) async {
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

  Course _courseFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Course.fromMap(doc.id, data);
  }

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
