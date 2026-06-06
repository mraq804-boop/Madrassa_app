# Short Courses Registration — Design

**Status:** Approved (brainstorming)
**Date:** 2026-05-16

## Goal

Add admin-managed **short courses** that get assigned to specific madrassas. Each
assigned madrassa sees the course poster on its dashboard and can register
participants (existing students or ad-hoc new people). Admin sees every
registration across madrassas via per-course drill-down with per-madrassa groups.

## Background

The app already models:

- `mosques` (madrassas) — `Mosque` model, `FirebaseService.getMosques()`.
- `users` — `UserRole.admin` and `UserRole.madrassa`; madrassa users carry a
  `mosqueId`.
- `students` and `faculty` — scoped per madrassa via a `mosqueId` field;
  admin sees all, madrassa users see only their own.

Short courses are net-new. They reuse the same scoping convention (the
`mosqueId` filter) and the same `FirebaseService` + screens-per-feature
structure as students and faculty.

## Approach

Two new top-level Firestore collections (`courses`, `course_registrations`)
following the existing flat-collection pattern. UI mirrors the existing
list/detail/form trio used for students. Permissions enforced both in the UI
(visibility, role checks) and in Firestore security rules
(`firestore.rules`, added in this work).

## Data model

### `courses`

Admin-owned. One document per course offering.

```
id                  auto
title               string          required
description         string          required (long form, shown on poster card)
posterUrl           string?         Firebase Storage URL — optional but UX-important
startDate           Timestamp       required
endDate             Timestamp       required
assignedMosqueIds   string[]        mosque ids this course is offered at
createdAt           serverTimestamp
updatedAt           serverTimestamp
```

**Derived status** (not stored):

- `upcoming` — `now < startDate`
- `active` — `startDate ≤ now ≤ endDate`
- `ended` — `now > endDate`

### `course_registrations`

One document per registrant, per course, per madrassa.

```
id              auto
courseId        string                required
mosqueId        string                required (registering madrassa)
studentId       string?               set when picked from existing students
name            string                required (snapshotted)
fatherName      string?               optional (snapshotted)
contactNumber   string?               optional (snapshotted)
registeredBy    string                auth uid of the madrassa user
registeredAt    serverTimestamp
```

**Why snapshot name/fatherName/contactNumber even when `studentId` is set:**
admin lists render without a join, and the record survives if the underlying
student is later renamed or deleted.

### Dart models

- `lib/models/course.dart` — `Course`
- `lib/models/course_registration.dart` — `CourseRegistration`

Plain immutable Dart, mirroring the style of `Mosque` and `Student`.

## Service layer

All methods land in `lib/services/firebase_service.dart`, alongside the
existing `getStudents`, `addFaculty`, etc.

### Courses

- `getCourses({String? mosqueId})` — null → all (admin); set → courses where
  `assignedMosqueIds` array-contains that id (madrassa).
- `getCourseById(String id)`
- `addCourse(Course course)` — admin only.
- `updateCourse(String id, Course course)`
- `deleteCourse(String id)` — cascades: batch-deletes all registrations with
  that `courseId` (in chunks of 500), then deletes poster image from Storage,
  then deletes the course doc.
- `assignCourseToMosques(String courseId, List<String> mosqueIds)` —
  convenience update of `assignedMosqueIds`.

### Registrations

- `getRegistrations({String? courseId, String? mosqueId})` — both optional,
  chain `where` clauses.
- `getRegistrationCount({required String courseId, String? mosqueId})` —
  uses Firestore `.count()` aggregation. With `mosqueId` set → per-madrassa
  count (dashboard badge). Without → total across madrassas (admin drill-down
  header).
- `addRegistration(CourseRegistration reg)` — if `studentId` is non-null,
  first queries for an existing registration matching `(courseId, studentId)`
  and refuses if one exists.
- `deleteRegistration(String id)` — UI gates by role/ownership; rules enforce.

### Poster upload

Reuses the existing `FirebaseStorageService` (same as student/faculty profile
images). Storage path: `course_posters/{courseId}.jpg`.

### Firestore helpers

`_courseFromFirestore` / `_courseToFirestore` and `_registrationFromFirestore`
/ `_registrationToFirestore` follow the existing private-helper pattern in
`firebase_service.dart`.

## Permissions and scoping

### UI

| Action                              | Admin | Madrassa user                           |
| ----------------------------------- | ----- | --------------------------------------- |
| List/search courses                 | All   | Only where their mosqueId ∈ assigned    |
| Create / edit / delete a course     | Yes   | Hidden                                  |
| Assign / unassign mosques           | Yes   | Hidden                                  |
| Register someone for a course       | Yes (must pick a mosque) | Yes — implicit own mosque |
| View registration roster            | All madrassas, grouped | Only their own madrassa     |
| Delete a registration               | Any   | Only ones with their own mosqueId       |

`UserModel.isAdmin` / `isMadrassa` drive every UI gate.

### Firestore security rules

`firestore.rules` does not currently exist in the repo, so the v1 work
**creates** it. Because Firestore denies by default once any rules file is
deployed, the new file must also cover existing collections — otherwise the
rest of the app breaks.

The v1 rules file:

- **`courses/*`** (new, constrained):
  - **read:** `isAdmin` OR `requestUser.mosqueId in resource.data.assignedMosqueIds`
  - **write:** `isAdmin` only
- **`course_registrations/*`** (new, constrained):
  - **read:** `isAdmin` OR `resource.data.mosqueId == requestUser.mosqueId`
  - **create:** `isAdmin` OR `request.resource.data.mosqueId == requestUser.mosqueId`
  - **delete:** `isAdmin` OR `resource.data.mosqueId == requestUser.mosqueId`
- **All other existing collections** (`mosques`, `students`, `faculty`,
  `departments`, `users`): permissive baseline — `allow read, write: if request.auth != null`.
  This preserves current behavior. Hardening these is out of scope for v1
  and tracked as a follow-up.

Rules read the caller's profile from `users/{uid}` to look up `role` and
`mosqueId`.

## UI screens

Five new files under `lib/screens/`, plus one dashboard widget.

### `courses_list_screen.dart`

Courses index, scoped by role.

- Admin: every course, "+" FAB to create. Row shows title, dates, status badge,
  total registration count, assigned-madrassa count.
- Madrassa user: only courses assigned to them, no FAB. Row shows title, dates,
  status badge, and their madrassa's registration count.

Mirrors `lib/screens/students_list_screen.dart`.

### `add_edit_course_screen.dart` (admin only)

Form fields:

- Title (required)
- Description (required, multiline)
- Poster upload (via `FirebaseStorageService`, optional)
- Start date / end date (date pickers, end ≥ start enforced)
- Mosques multi-select (chip list, populated from `getMosques()`) → `assignedMosqueIds`

Mirrors `lib/screens/add_edit_user_screen.dart`.

### `course_detail_screen.dart`

Drill-down for one course.

Header for everyone: poster, title, description, dates, derived status, total
count.

Body:

- **Admin:** registrations grouped by madrassa via expansion tiles, each with a
  per-madrassa count. Mosques no longer in `assignedMosqueIds` but with
  historical registrations show with an `(unassigned)` tag.
- **Madrassa user:** flat list of own madrassa's registrants only, plus a
  `+ Register` button.

Each registrant row: name, fatherName, contactNumber, registeredAt. Trailing
delete icon respecting Section *Permissions and scoping*.

### `course_registration_screen.dart`

Toggle at top: **Existing student** | **New person**.

- Existing-student mode: searchable dropdown fed by
  `getStudents(mosqueId: currentMosqueId)`. Selecting auto-populates
  name/fatherName/contactNumber as read-only preview.
- New-person mode: text fields — name (required), fatherName, contactNumber.

Madrassa users: mosque is implicit. Admin: extra mosque dropdown at top.

Submit calls `addRegistration` with `studentId` set in existing-student mode,
`null` in new-person mode. Duplicate-collision error surfaces a toast.

### `widgets/assigned_courses_strip.dart`

Horizontal scroll of poster cards inserted into the existing dashboards
(`personal_dashboard_screen.dart` and `central_dashboard_screen.dart`).

- For madrassa users: cards = active+upcoming courses assigned to their mosque,
  with their madrassa's count badge.
- For admin: same widget reused, showing active+upcoming courses with total
  count badges.

Tap → opens `course_detail_screen.dart`.

### Navigation entry point

Add a "Short Courses" tile or menu entry to the existing dashboards, opening
`courses_list_screen.dart`. Same placement and style as existing tiles
("Students", "Faculty", etc).

## Lifecycle and edge cases

- **Course ended (`now > endDate`):** registration is blocked at the UI layer.
  The registration screen opens but submit shows a "registrations closed"
  toast. No backend constraint.
- **Mosque unassigned from a course:** existing registrations remain. Admin's
  drill-down shows that mosque's group with an `(unassigned)` tag. The mosque
  no longer sees the course in its list.
- **Course deleted:** cascade — batch-delete all `course_registrations` with
  that `courseId` in 500-doc chunks, delete poster image from Firebase Storage,
  delete the course doc.
- **Student deleted while registrations reference them:** registration retains
  snapshotted name/fatherName/contactNumber and the now-dangling `studentId`.
  Detail screen tags such rows `(former student)`. No background cleanup.
- **Duplicate registration:** blocked when both `studentId` and `courseId`
  match an existing registration. Ad-hoc (new-person) registrations are not
  deduped — accepted.
- **Poster upload failure:** course saves with `posterUrl == null`; UI falls
  back to a placeholder. Non-blocking error toast.
- **Listing performance:** `getRegistrationCount` uses Firestore `.count()`
  aggregation server-side, one query per visible card. If many-courses ×
  many-madrassas becomes slow, the follow-up is denormalized
  `registrationCounts: {mosqueId: int, total: int}` on the course doc via
  transaction. **Out of scope for v1.**

## Out of scope (v1)

- Capacity / seat limits
- Fees
- Instructor field
- Registration deadlines independent of `endDate`
- Self-service registration (public-facing form)
- Notifications / reminders
- Editing a registration after creation (current scope: create + delete only)
- Denormalized count caching on course docs
- Hardening security rules for existing collections beyond the auth-only baseline

## File inventory

**New files:**

- `lib/models/course.dart`
- `lib/models/course_registration.dart`
- `lib/screens/courses_list_screen.dart`
- `lib/screens/add_edit_course_screen.dart`
- `lib/screens/course_detail_screen.dart`
- `lib/screens/course_registration_screen.dart`
- `lib/widgets/assigned_courses_strip.dart`
- `firestore.rules`

**Modified files:**

- `lib/services/firebase_service.dart` — new course/registration methods and
  helpers.
- `lib/screens/personal_dashboard_screen.dart` — embed
  `assigned_courses_strip` and "Short Courses" navigation entry.
- `lib/screens/central_dashboard_screen.dart` — same as above for admin.
