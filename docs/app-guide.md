# Madrassa App — User Guide

A simple walkthrough of how the app works, who can do what, and how to get from sign-up to running an active madrassa.

---

## 1. Roles

The app has two roles. Your role is set in your Firestore `users/{uid}` document.

| Role         | What they can do                                                                 |
|--------------|----------------------------------------------------------------------------------|
| **admin**    | Sees everything across all madrassas. Creates mosques, courses, assigns users.   |
| **madrassa** | Sees only their own madrassa's data. Manages their students/faculty/attendance.  |

**Important:** the signup form only creates **madrassa** accounts. Admins are minted manually by editing a user's `role` field in the Firebase Console (Firestore → `users/{uid}` → set `role: "admin"`). This closes the self-promotion hole.

---

## 2. First-time setup (admin)

1. **Create the first admin** — sign up via the app, then open Firebase Console → Firestore → `users/{your-uid}` → set `role: "admin"`. Log out and back in.
2. **Create the mosques** — Drawer → Mosques → add each madrassa you manage (name, area, address, departments).
3. **Wait for madrassa signups** — when a madrassa user signs up, they land in the Pending Approvals queue.

---

## 3. Sign-up & login flow

### Sign-up (madrassa users only)
1. Open the app → tap **Sign Up**.
2. Fill name / email / password.
3. Account is created with `role: madrassa`, `mosqueId: null`.
4. User lands on the dashboard but sees "Your account isn't linked to a madrassa yet" on the data screens. They wait for admin approval.

### Login
- **Admin** → lands on **Central Dashboard** (tab 0).
- **Madrassa** → lands on their **Personal Dashboard** (tab 0).

### About screen
- Available in the side drawer for everyone — opens the original "شعبہ تعلیم" leadership / vision / mission page.

---

## 4. Admin flow

### Central Dashboard (tab 0)
- Vision & mission snapshot.
- **Active Short Courses (all madrassas)** strip — every course currently running or upcoming.
- **Collective Links**:
  - Mosques — full mosque CRUD.
  - Departments — departments catalog.
  - Faculty — every faculty member across all mosques.
  - Students — every student across all mosques.
  - **Short Courses** — manage course offerings.
  - **Pending Approvals** — list of madrassa users waiting for a mosque assignment.

### Pending Approvals
- One row per madrassa user with `mosqueId == null`.
- Tap **Assign Mosque** → pick a mosque from the dropdown → user is linked.
- Tap **Deactivate** (block icon) → user is soft-deleted (`isActive: false`) and disappears from the list.

### Short Courses (admin)
- **+ New Course** (FAB) → title, description, start/end dates, **assigned madrassas** (multi-select chips).
- Course list shows status pills (UPCOMING / ACTIVE / ENDED).
- Tap any course → drill-down with registrations grouped by madrassa.
- Edit / delete from the course detail screen — delete **cascades** to all registrations.

### Bottom navigation (admin)
`Dashboard / Mosques / Departments / Faculty / Students`

---

## 5. Madrassa flow

### Personal Dashboard (tab 0)
- AppBar title shows your mosque name.
- **Stat cards**: Total Students, Faculty count.
- **Active Short Courses strip** — only courses your madrassa is assigned to.
- **Attendance Today** — three counts: *Present / Absent / Unmarked*, with a green progress bar showing percentage marked present.
- **Recent Admissions** — last 3 students sorted by admission date.

### Quick-action FAB (bottom right)
The lightning-bolt FAB expands to four mini buttons:

| Icon          | Action                                                                |
|---------------|------------------------------------------------------------------------|
| 👤 Students    | Open the students list                                                |
| 👥 Faculty     | Open the faculty list                                                 |
| 🎓 Short Courses | Open courses assigned to your madrassa                              |
| 📅 Attendance  | Open the **Daily Attendance** bulk-mark screen                        |

### Daily Attendance
1. Defaults to **today**. Tap the calendar icon in the AppBar (or the **Change** button) to pick a past date.
2. Each student row has **P** / **A** chips — tap one to set state. Unmarked stays unmarked (no record).
3. Bulk toggles: **All present** / **All absent** / **Clear**.
4. Tap **Save Attendance** at the bottom — writes one document per (student, date) to `attendance_records`. Re-saving the same date overwrites without duplicates.

### Short-course registration
- Open a course you're assigned to.
- Tap **+ Register** (FAB).
- Choose **Existing student** (dropdown of your madrassa's students) **or** **New person** (name, father's name, contact).
- Duplicate guard: registering the same student for the same course twice is blocked with a snackbar.

### Bottom navigation (madrassa)
`Dashboard / Faculty / Students`

---

## 6. Data model summary

| Collection            | Doc ID                       | Purpose                                           |
|-----------------------|------------------------------|---------------------------------------------------|
| `users`               | Firebase Auth UID            | Profile + role + mosqueId link                    |
| `mosques`             | auto                         | One per madrassa institution                      |
| `students`            | auto                         | Carries `mosqueId` for scoping                    |
| `faculty`             | auto                         | Carries `mosqueId` for scoping                    |
| `departments`         | auto                         | Catalog of department names                       |
| `courses`             | auto                         | `assignedMosqueIds: string[]` per course          |
| `course_registrations`| auto                         | One per (course, mosque, registrant)              |
| `attendance_records`  | `{studentId}_{YYYYMMDD}`     | Idempotent: one upsert per student per day        |

**Scoping pattern:** every per-madrassa doc carries `mosqueId`. Service-layer queries filter by it; admin passes `null` to bypass.

---

## 7. Security & rules

- `firestore.rules` lives at the repo root. It's **created** but not auto-deployed — run `firebase deploy --only firestore:rules` to push it.
- Rules grant:
  - `courses`: read if you're admin OR your mosqueId ∈ assignedMosqueIds. Write: admin only.
  - `course_registrations`: read/create/delete if you're admin OR if `mosqueId == yours`. No updates (create + delete only).
  - All other collections: `request.auth != null` (auth-only baseline) — hardening these is a planned follow-up.

**Defense in depth:** the UI also blocks unlinked madrassa users from reading or writing other mosques' data, so even before rules are deployed, the app doesn't leak.

---

## 8. Common workflows

### "I'm a new madrassa user — how do I see my data?"
1. Sign up.
2. Tell the admin to assign you a mosque (they go to **Central Dashboard → Pending Approvals → Assign Mosque**).
3. Pull-to-refresh on the Students / Faculty / Dashboard screens — your mosque's data now appears. No logout needed (the screens re-fetch your user doc on each load).

### "How do I add a student?"
- Personal Dashboard → FAB → **Students** → **+ Add Student** FAB on the list screen. (Or from the list screen directly.)
- You must be linked to a mosque first.

### "Mark today's attendance for the whole class"
1. Dashboard → FAB → **Attendance**.
2. Tap **All present** (or mark individually).
3. **Save Attendance**. Snackbar confirms.
4. Back on the dashboard, the Attendance Today card now reflects the counts.

### "Create a short course and let two madrassas register people"
1. Admin → Central Dashboard → **Short Courses** → **+ New Course**.
2. Title, description, start + end dates, select two madrassas from the chip list, save.
3. Each assigned madrassa user sees the course on their dashboard strip and in their Courses list.
4. They tap **Register** to enroll existing students or ad-hoc people.
5. Admin opens the course → drill-down shows registrations grouped by madrassa.

### "Promote a user to admin"
- App can't do this. Firebase Console → Firestore → `users/{uid}` → change `role` to `"admin"`. The user will see admin features on next login.

---

## 9. Known limitations

- **No bulk student import** — students are added one at a time via the form.
- **No attendance history view per student yet** — `attendance_records` stores it but no UI walks the timeline. The dashboard counts today only.
- **Short course posters disabled** — `posterUrl` exists in the data model but the add/edit form doesn't expose a picker (was removed to avoid web-upload friction). Posters set manually via Firestore Console will display.
- **No password reset UI** — wired in Firebase Auth but no front-end button yet.
- **No email notifications** — assignment / approval events are silent; users learn by checking the app.
- **Web-only Google Sign-In is hidden** — the button was removed because the web client ID isn't configured. Email/password works on all platforms.

---

## 10. Source-of-truth files

- Spec for short courses: [docs/superpowers/specs/2026-05-16-short-courses-registration-design.md](superpowers/specs/2026-05-16-short-courses-registration-design.md)
- Implementation plan: [docs/superpowers/plans/2026-05-16-short-courses-registration.md](superpowers/plans/2026-05-16-short-courses-registration.md)
- Models live in [lib/models/](../lib/models/), screens in [lib/screens/](../lib/screens/), service layer in [lib/services/firebase_service.dart](../lib/services/firebase_service.dart).
