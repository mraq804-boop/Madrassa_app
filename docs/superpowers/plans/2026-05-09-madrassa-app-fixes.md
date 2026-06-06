# Madrassa App — Four UX Fixes Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix four UX issues in the Flutter Madrassa app: department-scoped mosque listing, multi-select departments in Add Faculty, CNIC/B-Form auto-formatting, and Teaching/Non-Teaching tab carry-through.

**Architecture:** Five focused tasks. Task 1 introduces a reusable `CnicInputFormatter` utility (the only piece worth unit-testing in isolation). Task 2 wires it into the three existing CNIC fields. Task 3 widens Faculty's department from single-string to list (model + Firestore serialization + UI + read sites). Task 4 refactors `FacultyListScreen` from `DefaultTabController` to a stateful `TabController` so the FAB can pass the active tab's type into `AddFacultyScreen`, which then hides its own Type dropdown. Task 5 threads an optional `Department` filter from `DepartmentsScreen` into `MosquesListScreen`.

**Tech Stack:** Flutter 3.x, Dart, `cloud_firestore`, `google_fonts`. No new dependencies.

---

## File Structure

**Create:**
- `lib/utils/cnic_formatter.dart` — `CnicInputFormatter` (TextInputFormatter) + `cnicValidator` function
- `test/utils/cnic_formatter_test.dart` — pure unit tests for the formatter and validator

**Modify:**
- `lib/models/faculty.dart` — `String department` → `List<String> departments` with backwards-compatible factory
- `lib/services/firebase_service.dart` — Faculty serialization reads/writes `departments` array; falls back to legacy `department` string on read
- `lib/screens/add_faculty_screen.dart` — replace dropdown with `Wrap` of `FilterChip`, apply `CnicInputFormatter`, accept `initialType` and conditionally hide Type dropdown
- `lib/screens/faculty_list_screen.dart` — `DefaultTabController` → stateful `TabController`, pass `initialType` to `AddFacultyScreen`, render `faculty.departments` joined
- `lib/screens/faculty_detail_screen.dart` — render `faculty.departments` joined in header and Professional Information section
- `lib/screens/student_registration_screen.dart` — apply `CnicInputFormatter` to B-Form Number and to the parents' "National ID Card Number" field; convert that parents' field from a throwaway `TextEditingController()` to a real controller
- `lib/screens/departments_screen.dart` — pass `filterDepartment: department` when navigating to `MosquesListScreen`
- `lib/screens/mosques_list_screen.dart` — accept `final Department? filterDepartment`, filter `_mosques` after load, show department in header chip and in empty-state message

---

## Task 1: CNIC Input Formatter Utility

**Why first:** Pure logic, no Flutter state, ideal for unit tests. Task 2 depends on it.

**Files:**
- Create: `lib/utils/cnic_formatter.dart`
- Create: `test/utils/cnic_formatter_test.dart`

**Behavior contract:**
- Strip all non-digit characters from any input the user types or pastes
- Cap to 13 digits
- Insert dashes after the 5th and 12th digit → `35202-1234567-1`
- Maintain a sane caret position (caret never lands inside the dashes the formatter just inserted)
- A separate `cnicValidator(String?)` returns `null` when exactly 13 digits are present, `'Enter a valid 13-digit CNIC'` otherwise. An empty value returns `'CNIC is required'` (caller decides whether to chain it with `validator`)

- [ ] **Step 1.1: Write the failing tests**

Create `test/utils/cnic_formatter_test.dart`:

```dart
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:madrassa_app/utils/cnic_formatter.dart';

TextEditingValue _format(String input) {
  final formatter = CnicInputFormatter();
  return formatter.formatEditUpdate(
    TextEditingValue.empty,
    TextEditingValue(
      text: input,
      selection: TextSelection.collapsed(offset: input.length),
    ),
  );
}

void main() {
  group('CnicInputFormatter', () {
    test('inserts first dash after 5 digits', () {
      expect(_format('35202').text, '35202');
      expect(_format('352021').text, '35202-1');
    });

    test('inserts second dash after 12 digits', () {
      expect(_format('352021234567').text, '35202-1234567');
      expect(_format('3520212345671').text, '35202-1234567-1');
    });

    test('caps at 13 digits even if user types more', () {
      expect(_format('35202123456712345').text, '35202-1234567-1');
    });

    test('strips non-digit characters', () {
      expect(_format('abc35202xyz1234567!1').text, '35202-1234567-1');
    });

    test('handles already-formatted input idempotently', () {
      expect(_format('35202-1234567-1').text, '35202-1234567-1');
    });

    test('empty input stays empty', () {
      expect(_format('').text, '');
    });

    test('places caret at end of formatted text', () {
      final result = _format('352021');
      expect(result.selection.baseOffset, result.text.length);
    });
  });

  group('cnicValidator', () {
    test('returns required message on empty', () {
      expect(cnicValidator(''), 'CNIC is required');
      expect(cnicValidator(null), 'CNIC is required');
    });

    test('returns invalid message when fewer than 13 digits', () {
      expect(cnicValidator('35202-1234567'), 'Enter a valid 13-digit CNIC');
      expect(cnicValidator('1234'), 'Enter a valid 13-digit CNIC');
    });

    test('accepts exactly 13 digits with dashes', () {
      expect(cnicValidator('35202-1234567-1'), null);
    });

    test('accepts exactly 13 digits without dashes', () {
      expect(cnicValidator('3520212345671'), null);
    });
  });
}
```

- [ ] **Step 1.2: Run the tests to verify they fail**

Run from `D:\Projects\madrassa_app`:

```powershell
flutter test test/utils/cnic_formatter_test.dart
```

Expected: FAIL with errors about `CnicInputFormatter` and `cnicValidator` being undefined / `cnic_formatter.dart` not found.

- [ ] **Step 1.3: Write the implementation**

Create `lib/utils/cnic_formatter.dart`:

```dart
import 'package:flutter/services.dart';

/// Formats a Pakistani CNIC / B-Form number as the user types: 13 digits split
/// into 5-7-1 groups by dashes (e.g. 35202-1234567-1). Non-digit input is
/// stripped; input is capped at 13 digits.
class CnicInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'\D'), '');
    final capped = digitsOnly.length > 13
        ? digitsOnly.substring(0, 13)
        : digitsOnly;

    final buffer = StringBuffer();
    for (var i = 0; i < capped.length; i++) {
      if (i == 5 || i == 12) buffer.write('-');
      buffer.write(capped[i]);
    }
    final formatted = buffer.toString();

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Validates that a CNIC contains exactly 13 digits (dashes optional).
/// Returns null when valid; otherwise returns a user-facing error message.
String? cnicValidator(String? value) {
  if (value == null || value.isEmpty) return 'CNIC is required';
  final digits = value.replaceAll(RegExp(r'\D'), '');
  if (digits.length != 13) return 'Enter a valid 13-digit CNIC';
  return null;
}
```

- [ ] **Step 1.4: Run the tests to verify they pass**

```powershell
flutter test test/utils/cnic_formatter_test.dart
```

Expected: All 11 tests PASS.

- [ ] **Step 1.5: Commit**

```powershell
git add lib/utils/cnic_formatter.dart test/utils/cnic_formatter_test.dart
git commit -m "feat: add CnicInputFormatter and cnicValidator utility"
```

---

## Task 2: Apply CNIC Formatter to All ID Card Fields

**Why:** Issue #3. Three CNIC fields exist across two screens; all should auto-format.

**Files:**
- Modify: `lib/screens/add_faculty_screen.dart` (lines 234-249, the ID Card field)
- Modify: `lib/screens/student_registration_screen.dart` (line 81 B-Form, line 112 Parents' National ID Card)

- [ ] **Step 2.1: Apply formatter to Faculty ID Card field**

In `lib/screens/add_faculty_screen.dart`:

Add at the top of the imports (after the existing `package:flutter/material.dart` import):

```dart
import 'package:flutter/services.dart';
import '../utils/cnic_formatter.dart';
```

Replace the `// ID Card Number` block (currently lines 233-250) with:

```dart
              // ID Card Number
              TextFormField(
                controller: _idCardController,
                keyboardType: TextInputType.number,
                inputFormatters: [CnicInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'ID Card Number *',
                  hintText: '35202-1234567-1',
                  prefixIcon: const Icon(Icons.badge),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: cnicValidator,
              ),
              const SizedBox(height: 16),
```

- [ ] **Step 2.2: Apply formatter to Student B-Form and Parents' CNIC**

In `lib/screens/student_registration_screen.dart`:

Add at the top of the imports (after `package:flutter/material.dart`):

```dart
import 'package:flutter/services.dart';
import '../utils/cnic_formatter.dart';
```

Add a new controller field next to the others (after `_admissionNumberController`):

```dart
  final _parentIdCardController = TextEditingController();
```

Add to `dispose()` (after `_admissionNumberController.dispose();`):

```dart
    _parentIdCardController.dispose();
```

Replace the B-Form line (currently `_buildTextField(_bFormController, 'B-Form Number', Icons.badge),` at line 81) with:

```dart
              _buildCnicField(_bFormController, 'B-Form Number', Icons.badge),
```

Replace the Parents' "National ID Card Number" line (currently `_buildTextField(TextEditingController(), 'National ID Card Number *', Icons.credit_card),` at line 112) with:

```dart
              _buildCnicField(_parentIdCardController, 'National ID Card Number *', Icons.credit_card),
```

Add a new helper method right above `_buildTextField` (or anywhere in the State class):

```dart
  Widget _buildCnicField(TextEditingController controller, String label, IconData icon) {
    final isRequired = label.contains('*');
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [CnicInputFormatter()],
        decoration: InputDecoration(
          labelText: label,
          hintText: '35202-1234567-1',
          prefixIcon: Icon(icon, color: AppColors.primaryGreen),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        validator: isRequired ? cnicValidator : (v) {
          if (v == null || v.isEmpty) return null;
          return cnicValidator(v);
        },
      ),
    );
  }
```

- [ ] **Step 2.3: Run flutter analyze**

```powershell
flutter analyze lib/screens/add_faculty_screen.dart lib/screens/student_registration_screen.dart
```

Expected: No issues found.

- [ ] **Step 2.4: Manual verification**

Run the app:

```powershell
flutter run
```

Then:
1. Navigate to a mosque → Faculty → Add Faculty. Type letters and digits into ID Card Number — only digits should appear, dashes should auto-insert at positions 5 and 12. Try to type more than 13 digits — input should refuse beyond `35202-1234567-1`. Submit empty → see "CNIC is required". Submit `35202-12345` → see "Enter a valid 13-digit CNIC".
2. Navigate to Students → Add Student. Same checks on B-Form Number (optional, empty allowed) and Parents' "National ID Card Number" (required).

- [ ] **Step 2.5: Commit**

```powershell
git add lib/screens/add_faculty_screen.dart lib/screens/student_registration_screen.dart
git commit -m "feat: auto-format and validate CNIC/B-Form fields across forms"
```

---

## Task 3: Multi-Select Departments in Add Faculty

**Why:** Issue #2. Faculty currently belongs to one department; user wants multi-select. This is a model + Firestore + UI change with a backwards-compatibility shim for existing single-string records.

**Files:**
- Modify: `lib/models/faculty.dart`
- Modify: `lib/services/firebase_service.dart` (Faculty (de)serialization, lines 319-369)
- Modify: `lib/screens/add_faculty_screen.dart` (state, dropdown, save call)
- Modify: `lib/screens/faculty_list_screen.dart` (line 293, sample data)
- Modify: `lib/screens/faculty_detail_screen.dart` (lines 53, 89)

- [ ] **Step 3.1: Update the Faculty model**

Replace the entire contents of `lib/models/faculty.dart` with:

```dart
class Faculty {
  final String id;
  final String name;
  final String fatherName;
  final String idCardNumber;
  final List<String> departments;
  final String grade;
  final String type; // 'teaching' or 'non-teaching'
  final String? responsibility;
  final String? profileImageUrl;
  final DateTime? dateOfBirth;
  final String? nationality;
  final String? gender;
  final String? domicile;
  final String? maritalStatus;
  final String? permanentAddress;
  final String? mobileNumber;
  final String? whatsappNumber;
  final String? mosqueId;

  Faculty({
    required this.id,
    required this.name,
    required this.fatherName,
    required this.idCardNumber,
    required this.departments,
    required this.grade,
    required this.type,
    this.responsibility,
    this.profileImageUrl,
    this.dateOfBirth,
    this.nationality,
    this.gender,
    this.domicile,
    this.maritalStatus,
    this.permanentAddress,
    this.mobileNumber,
    this.whatsappNumber,
    this.mosqueId,
  });

  /// Comma-separated departments for compact display in lists/cards.
  String get departmentsLabel => departments.join(' • ');
}
```

- [ ] **Step 3.2: Update Firestore (de)serialization**

In `lib/services/firebase_service.dart`, replace the `_facultyFromFirestore` method (lines 319-343) with:

```dart
  // Helper Methods - Faculty
  Faculty _facultyFromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final List<String> departments;
    if (data['departments'] is List) {
      departments = List<String>.from(data['departments']);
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
```

In the same file, replace `_facultyToFirestore` (lines 345-369) with:

```dart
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
```

- [ ] **Step 3.3: Update Add Faculty screen — state and constructor wiring**

In `lib/screens/add_faculty_screen.dart`:

Replace the line `String? _selectedDepartment;` (around line 26) with:

```dart
  final Set<String> _selectedDepartments = <String>{};
```

In `initState()`, replace `_selectedDepartment = f.department;` (around line 54) with:

```dart
      _selectedDepartments.addAll(f.departments);
```

In `_handleSave()`, replace `department: _selectedDepartment ?? '',` (around line 114) with:

```dart
        departments: _selectedDepartments.toList(),
```

- [ ] **Step 3.4: Update Add Faculty screen — replace dropdown with FilterChips**

In `lib/screens/add_faculty_screen.dart`, replace the `// Department` block (currently lines 251-275, the `DropdownButtonFormField<String>` and the trailing `SizedBox`) with:

```dart
              // Departments (multi-select)
              FormField<Set<String>>(
                initialValue: _selectedDepartments,
                validator: (value) {
                  if (_selectedDepartments.isEmpty) return 'Please select at least one department';
                  return null;
                },
                builder: (state) {
                  return InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Departments *',
                      prefixIcon: const Icon(Icons.school),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      errorText: state.errorText,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _departments.map((d) {
                          final selected = _selectedDepartments.contains(d.name);
                          return FilterChip(
                            label: Text('${d.nameEn} - ${d.name}'),
                            selected: selected,
                            onSelected: (isSelected) {
                              setState(() {
                                if (isSelected) {
                                  _selectedDepartments.add(d.name);
                                } else {
                                  _selectedDepartments.remove(d.name);
                                }
                                state.didChange(_selectedDepartments);
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
```

- [ ] **Step 3.5: Update Faculty list card to display joined departments**

In `lib/screens/faculty_list_screen.dart`, replace `faculty.department,` (line 293, inside `_buildFacultyCard`) with:

```dart
                      faculty.departmentsLabel,
```

In the same file, the `_sampleFaculty` getter (lines 56-94) currently uses `department: 'حفظ القرآن'` etc. Replace each `department: '<value>'` with `departments: const ['<value>']`. Concretely:
- Line 64: `department: 'حفظ القرآن',` → `departments: const ['حفظ القرآن'],`
- Line 71: `department: 'ناظرة القرآن',` → `departments: const ['ناظرة القرآن'],`
- Line 79: `department: 'درس نظامی',` → `departments: const ['درس نظامی'],`
- Line 88: `department: 'Administration',` → `departments: const ['Administration'],`

- [ ] **Step 3.6: Update Faculty detail screen**

In `lib/screens/faculty_detail_screen.dart`, replace `faculty.department,` at line 53 (the header subtitle) with:

```dart
                    faculty.departmentsLabel,
```

Replace `_buildInfoRow('Department', faculty.department),` at line 89 with:

```dart
                _buildInfoRow('Department', faculty.departmentsLabel),
```

- [ ] **Step 3.7: Run flutter analyze**

```powershell
flutter analyze
```

Expected: No issues found. If any other file references `faculty.department`, fix it the same way (`faculty.departments.join(' • ')` for display, `faculty.departments` for logic).

- [ ] **Step 3.8: Manual verification**

```powershell
flutter run
```

1. Add a new faculty member: select two departments via FilterChips → save → confirm both appear in Faculty list card and detail screen
2. Edit an existing faculty member that was created **before** this change (single legacy `department` string in Firestore): confirm the chip for that one department is pre-selected (backwards-compat shim)
3. Try to save without selecting any department: see "Please select at least one department"

- [ ] **Step 3.9: Commit**

```powershell
git add lib/models/faculty.dart lib/services/firebase_service.dart lib/screens/add_faculty_screen.dart lib/screens/faculty_list_screen.dart lib/screens/faculty_detail_screen.dart
git commit -m "feat: support multiple departments per faculty member"
```

---

## Task 4: Carry Teaching/Non-Teaching Tab Into Add Faculty

**Why:** Issue #4. When the user opens Add Faculty from a tab, the Type field should be set automatically and the dropdown should disappear.

**Files:**
- Modify: `lib/screens/faculty_list_screen.dart` — `DefaultTabController` → stateful `TabController`, pass `initialType` to `AddFacultyScreen`
- Modify: `lib/screens/add_faculty_screen.dart` — accept optional `initialType`, hide Type dropdown when present

- [ ] **Step 4.1: Refactor Faculty list to use a stateful TabController**

In `lib/screens/faculty_list_screen.dart`:

Change the State declaration (line 18) to mix in `TickerProviderStateMixin`:

```dart
class _FacultyListScreenState extends State<FacultyListScreen>
    with TickerProviderStateMixin {
```

Add a `TabController` field next to the existing fields:

```dart
  late final TabController _tabController;
```

Add to `initState()` (before `_loadFaculty()`):

```dart
    _tabController = TabController(length: 2, vsync: this);
```

Add a `dispose()` override (it doesn't currently exist):

```dart
  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
```

Replace the entire `build()` method's `return DefaultTabController(...)` wrapper with a plain `Scaffold` that uses `_tabController`. Concretely, change line 98 from:

```dart
    return DefaultTabController(
      length: 2,
      child: Scaffold(
```

to:

```dart
    return Scaffold(
```

And change the closing of that Scaffold — remove the corresponding outer `)` for `DefaultTabController`. (The current build returns `DefaultTabController(... child: Scaffold(...))`; after this edit it returns `Scaffold(...)` directly.)

In the `TabBar` at line 106, add the controller:

```dart
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.primaryGreen,
```

In the `TabBarView` at line 206, add the controller:

```dart
                          child: TabBarView(
                            controller: _tabController,
                            children: [
```

In the `FloatingActionButton` `onPressed` (line 217), pass the active tab's type:

```dart
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            final initialType = _tabController.index == 0 ? 'teaching' : 'non-teaching';
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => AddFacultyScreen(
                  mosqueId: widget.mosqueId,
                  initialType: initialType,
                ),
              ),
            );
            if (result == true) {
              _loadFaculty();
            }
          },
```

- [ ] **Step 4.2: Add `initialType` parameter to AddFacultyScreen and hide the dropdown when present**

In `lib/screens/add_faculty_screen.dart`:

Update the constructor (lines 9-13):

```dart
class AddFacultyScreen extends StatefulWidget {
  final Faculty? faculty; // If provided, we're editing
  final String? mosqueId; // If provided, pre-fill mosque
  final String? initialType; // If provided, locks Type and hides the dropdown

  const AddFacultyScreen({super.key, this.faculty, this.mosqueId, this.initialType});
```

In `initState()`, after the `if (isEditing) { ... } else { _mosqueId = widget.mosqueId; }` block (around line 67), add:

```dart
    if (!isEditing && widget.initialType != null) {
      _selectedType = widget.initialType!;
    }
```

Replace the `// Type Selection` block (currently lines 294-323, the `DropdownButtonFormField<String>` for Type and its trailing `SizedBox`) with:

```dart
              // Type Selection — hidden when initialType is provided (came from a tab)
              if (widget.initialType == null && !isEditing) ...[
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  isExpanded: true,
                  menuMaxHeight: 300,
                  decoration: InputDecoration(
                    labelText: 'Type *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'teaching',
                      child: SizedBox(width: double.infinity, child: Text('Teaching')),
                    ),
                    DropdownMenuItem(
                      value: 'non-teaching',
                      child: SizedBox(width: double.infinity, child: Text('Non-Teaching')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        _selectedType = value;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
              ],
```

Note: when editing (`isEditing` true), the existing record's type stays whatever it was; the dropdown also stays hidden because changing type mid-edit is a separate concern. If the user later wants to switch a faculty member's type during edit, that's a follow-up.

- [ ] **Step 4.3: Run flutter analyze**

```powershell
flutter analyze
```

Expected: No issues found.

- [ ] **Step 4.4: Manual verification**

```powershell
flutter run
```

1. Open a mosque → Faculty → on the **Teaching** tab, tap "Add Faculty". The Add Faculty form should not show a Type dropdown. Save with all required fields → the new member appears under Teaching.
2. Switch to **Non-Teaching** tab, tap "Add Faculty". No Type dropdown. The "Responsibility" field should already be visible (because `_selectedType == 'non-teaching'`). Save → new member appears under Non-Teaching.
3. Edit an existing faculty member (open detail → edit). Type dropdown stays hidden; type does not change.

- [ ] **Step 4.5: Commit**

```powershell
git add lib/screens/faculty_list_screen.dart lib/screens/add_faculty_screen.dart
git commit -m "feat: carry Teaching/Non-Teaching tab selection into Add Faculty"
```

---

## Task 5: Filter Mosques by Selected Department

**Why:** Issue #1. Tapping a department card currently opens the unfiltered mosques list.

**Files:**
- Modify: `lib/screens/mosques_list_screen.dart`
- Modify: `lib/screens/departments_screen.dart` (line 98)

- [ ] **Step 5.1: Add `filterDepartment` parameter and apply the filter**

In `lib/screens/mosques_list_screen.dart`:

Update the imports — add the Department model:

```dart
import '../models/department.dart';
```

Update the constructor (lines 9-14):

```dart
class MosquesListScreen extends StatefulWidget {
  final Department? filterDepartment;

  const MosquesListScreen({super.key, this.filterDepartment});

  @override
  State<MosquesListScreen> createState() => _MosquesListScreenState();
}
```

Update `_loadMosques()` (lines 27-51) to apply the filter after fetching:

```dart
  Future<void> _loadMosques() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final all = await _firebaseService.getMosques();
      final filterName = widget.filterDepartment?.name;
      final filtered = filterName == null
          ? all
          : all.where((m) => m.departments.contains(filterName)).toList();
      setState(() {
        _mosques = filtered;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading mosques: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }
```

Update the header subtitle (line 177) to indicate the filter when active. Replace:

```dart
                                      Text(
                                        '${_mosques.length} ${_mosques.length == 1 ? 'mosque' : 'mosques'} registered',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white70,
                                        ),
                                      ),
```

with:

```dart
                                      Text(
                                        widget.filterDepartment != null
                                            ? '${_mosques.length} in ${widget.filterDepartment!.nameEn}'
                                            : '${_mosques.length} ${_mosques.length == 1 ? 'mosque' : 'mosques'} registered',
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          color: Colors.white70,
                                        ),
                                      ),
```

Update the empty-state message (lines 113-122) to reflect the filter. Replace:

```dart
                      Text(
                        'No mosques found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
```

with:

```dart
                      Text(
                        widget.filterDepartment != null
                            ? 'No mosques offer ${widget.filterDepartment!.nameEn}'
                            : 'No mosques found',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          color: AppColors.textSecondary,
                        ),
                      ),
```

- [ ] **Step 5.2: Pass the selected department from the Departments screen**

In `lib/screens/departments_screen.dart`, replace the `MaterialPageRoute` in the card's `onTap` (lines 96-101) with:

```dart
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => MosquesListScreen(filterDepartment: department),
            ),
          );
        },
```

- [ ] **Step 5.3: Run flutter analyze**

```powershell
flutter analyze lib/screens/mosques_list_screen.dart lib/screens/departments_screen.dart
```

Expected: No issues found.

- [ ] **Step 5.4: Manual verification**

```powershell
flutter run
```

1. Open Departments screen. Confirm at least one mosque has the "ناظرة القرآن" department in its `departments` list (add one via Add Mosque if needed).
2. Tap "Nazra Quran" — the mosques list should show only mosques that include this department. Header should read "N in Nazra Quran".
3. Tap a department that no mosque has — empty state reads "No mosques offer <name>".
4. From the bottom-nav (or wherever else `MosquesListScreen` is reached without a filter), confirm the unfiltered list still works the same as before.

- [ ] **Step 5.5: Commit**

```powershell
git add lib/screens/mosques_list_screen.dart lib/screens/departments_screen.dart
git commit -m "feat: scope mosques list to selected department"
```

---

## Final Verification

- [ ] **Step 6.1: Run the full analyzer**

```powershell
flutter analyze
```

Expected: No issues found.

- [ ] **Step 6.2: Run all tests**

```powershell
flutter test
```

Expected: All tests pass (formatter tests from Task 1).

- [ ] **Step 6.3: End-to-end smoke test**

```powershell
flutter run
```

Walk through all four scenarios in one session:
1. Tap a department → see only mosques with that department (Issue #1)
2. Add Faculty with two departments via FilterChips (Issue #2)
3. ID Card auto-formats to `XXXXX-XXXXXXX-X`, capped at 13 digits (Issue #3) — also test B-Form and Parents' CNIC in Student Registration
4. From Teaching tab → Add Faculty has no Type dropdown; new member lands in Teaching tab (Issue #4)
