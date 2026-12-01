# Admin Module — Features, Functions & Behaviour

This document describes everything available to the `ADMIN` role across the three
surfaces of EduFlow LMS:

| Surface | Location | Admin entry point |
| --- | --- | --- |
| REST API | `backend/src/routes/admin.routes.ts` | `POST /api/auth/login` → `/api/admin/*` |
| React web | `frontend/src/pages/admin/` | `http://localhost:5173/admin` |
| Flutter web/app | `mobile/lib/screens/admin/` | `/mobile/` → *Overview* tab |

Live deployment: `https://eduflow-lms-gamma-two.vercel.app` (React at `/`, Flutter at `/mobile/`).
Seeded admin account: `admin@eduflow.app` / `Admin@123`.

---

## 1. Access control

- All admin routes are guarded by `router.use(authenticate, authorize('ADMIN'))`
  (`backend/src/routes/admin.routes.ts:32`). There is no per-endpoint override.
- `authenticate` (`backend/src/middleware/auth.ts:30-56`) requires a Bearer JWT
  obtained from `POST /api/auth/login`; a deleted user is rejected with 401.
- `authorize('ADMIN')` (`backend/src/middleware/auth.ts:77-86`) returns 401 for a
  missing user and 401/403 for a role other than `ADMIN`.
- React: all `/admin/*` routes sit behind `<ProtectedRoute roles={["ADMIN"]} />`
  (`frontend/src/App.tsx:47-60`). The sidebar is built from `NAV_ITEMS.ADMIN`
  (`frontend/src/lib/nav.ts:25-38`).
- Flutter: `AppShell` builds a role-specific tab list; the admin tabs are
  Overview, Students, Mentors, Batches, Profile (`mobile/lib/screens/shell.dart:100-104`).
  The admin "Courses" card redirects to the Batches tab (`shell.dart:73-84`).

### API conventions

- Mount point: `app.use('/api/admin', adminRoutes)` (`backend/src/app.ts:123`).
- Envelope: `{ success: true, data: … }`, with `meta: { page, limit, total, totalPages }`
  on paginated lists and an optional `message` on mutations.
- Validation: Zod via `validate(schema)`; invalid input returns 422 with field details.
- List query defaults (`paginationSchema`): `page=1`, `limit=10` (max 100),
  `sortOrder=desc`, optional `search`, `sortBy`.
- Uploads use `multipart/form-data` (`image` for pictures, `file`/`video` for lessons).

---

## 2. Feature catalogue (API reference)

### 2.1 Dashboard

| Method | Endpoint | Function | Notes |
| --- | --- | --- | --- |
| GET | `/admin/dashboard` | `getDashboard` → `dashboardService.adminDashboard()` | Institution-wide counts, rates, charts and feeds |

Response `data`:

- `stats`: `totalStudents` (ACTIVE only), `totalMentors` (ACTIVE only),
  `totalBatches` (ACTIVE only), `totalCourses`, `todayAttendance`,
  `assignmentSubmissionRate` %, `assignmentSubmissionCount`, `submissionGradingRate` %.
- `charts`: `studentChart` (new students per month, last 6 months),
  `attendanceTrend` (attendance records per day, last 14 days).
- `recentActivities` (latest 10 `ActivityLog` entries with user name/role),
  `upcomingAnnouncements` (active announcements published now or in the future, latest 5),
  `upcomingAssignments` (due today onward, soonest first, latest 5, with batch name/code).

Calculation notes (`backend/src/services/dashboard.service.ts:22-116`): submission rate =
submissions in last 30 days / assignments created in last 30 days; grading rate =
submissions with marks / submissions with a non-PENDING status.

### 2.2 Students

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/students` | `listStudents` (search/status/batchId/gender, paginated) |
| POST | `/admin/students` | `createStudent` |
| GET | `/admin/students/:id` | `getStudent` (user, batch/course, last 60 attendance records, submissions) |
| PATCH | `/admin/students/:id` | `updateStudent` |
| DELETE | `/admin/students/:id` | `deleteStudent` |
| PATCH | `/admin/students/:id/status` | `setStudentStatus` |
| PATCH | `/admin/students/:id/batch` | `assignStudentBatch` |
| POST | `/admin/students/:id/reset-password` | `resetStudentPassword` |
| POST | `/admin/students/:id/profile-picture` | `uploadStudentPicture` |
| GET | `/admin/fees` | `listFees` (search/status, paginated; includes per-student fee summary) |
| GET | `/admin/fees/overview` | `feeOverview` (totals + paid/partial/unpaid counts) |
| GET | `/admin/students/:id/fee` | `getStudentFee` |
| PUT | `/admin/students/:id/fee` | `setStudentFee` (`setTotalFeeSchema`) |
| POST | `/admin/students/:id/payments` | `recordPayment` (`recordPaymentSchema`) |
| GET | `/admin/students/:id/payments` | `listPayments` (paginated) |
| GET | `/admin/students/:id/modules/access` | `listStudentModuleAccess` |
| PUT | `/admin/students/:id/modules/access` | `bulkSetStudentModuleAccess` (`bulkModuleAccessSchema`) |
| PUT | `/admin/students/:id/modules/:moduleId/access` | `setStudentModuleAccess` (`moduleAccessSchema`) |
| DELETE | `/admin/students/:id/modules/:moduleId/access` | `resetStudentModuleAccess` |
**Create rules** (`validators/index.schema.ts:20-37`, `student.service.ts:102-171`)

- Required: `fullName`, valid `email`; either `password` (≥8 chars) **or** `phone`
  (phone becomes the initial password when none is supplied).
- Optional: `phone`, `address`, `gender` (`MALE|FEMALE|OTHER`), `dateOfBirth`,
  `parentName`, `parentPhone`, `emergencyContact`, `batchId`.
- Duplicate email → 409. Batch must exist and have free capacity → 404/400.
- Admission number is generated as `EDF-<year>-NNNN` (`student.service.ts:96-100`).
- If assigned to a batch at creation, a `CourseEnrollment` is created for the batch's course.
- A welcome email is sent with the initial password.

**Other rules**

- `updateStudent` accepts profile fields only (not email, password or role).
- Status accepts `ACTIVE | SUSPENDED | INACTIVE`; changing status creates a SYSTEM
  notification to the student (`student.service.ts:259-280`).
- Batch assignment enforces capacity, keeps `CourseEnrollment` aligned with the new
  batch, and accepts `batchId: null` to unassign (`student.service.ts:282-323`).
- Password reset requires ≥8 chars, hashes the new password, clears `refreshToken`
  (forces re-login) and notifies the student (`student.service.ts:325-343`).
- Deletion is a full cascade: lesson progress, submissions, attendance, enrollments,
  targeted announcements (unlinked), messages, notifications, password resets,
  activity logs (user nulled), then Student + User records; logs a DELETE activity.

### 2.3 Mentors

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/mentors` | `listMentors` (paginated, searchable) |
| POST | `/admin/mentors` | `createMentor` |
| GET | `/admin/mentors/:id` | `getMentor` (batches + stats: batches, students, assignments created, graded submissions, average marks given) |
| PATCH | `/admin/mentors/:id` | `updateMentor` |
| DELETE | `/admin/mentors/:id` | `deleteMentor` |
| POST | `/admin/mentors/:id/reset-password` | `resetMentorPassword` |
| POST | `/admin/mentors/:id/profile-picture` | `uploadMentorPicture` |

**Create rules** (`index.schema.ts:63-76`, `mentor.service.ts:77-122`)

- Required: `fullName` (≥2 chars), valid `email`; either `password` (≥6 chars) or
  `phone` (phone used as the initial password).
- Optional: `department`, `qualification`, `subjects[]`. Duplicate email → 409.
- A welcome email is sent with the initial password.

**Other rules**: password reset clears `refreshToken`; deletion detaches all batches
(`mentorId = null`), deletes the mentor's assignments and their submissions,
reassigns their marked attendance to the acting admin, then removes the User
(`mentor.service.ts:192+`).

### 2.4 Batches

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/batches` | `listBatches` (paginated; filters incl. `status`) |
| POST | `/admin/batches` | `createBatch` |
| GET | `/admin/batches/:id` | `getBatch` (course, mentor, students + occupancy/attendance/marks analytics) |
| PATCH | `/admin/batches/:id` | `updateBatch` |
| DELETE | `/admin/batches/:id` | `deleteBatch` |
| POST | `/admin/batches/:id/students` | `assignStudents` (`studentIds[]`) |
| DELETE | `/admin/batches/:id/students/:studentId` | `removeStudent` |

**Batch fields** (`index.schema.ts:106-134`): `name` (required), `code` (unique),
`courseId` (required), `startDate`/`endDate` (valid dates, end ≥ start),
`capacity` (1–500, default 30), `status` (`ACTIVE|COMPLETED|ARCHIVED`),
`description`, `mentorId` (nullable), `classDays[]` (0–6, deduplicated and sorted),
`classTime` (`HH:mm`, 24-hour). A missing `code` is auto-generated from the course
code prefix + a random suffix; updates reject a capacity below the current student
count (`batch.service.ts:64-204`).

**Assignment rules** (`batch.service.ts:233-297`): duplicate IDs are removed; all
students must exist; capacity is checked against *new* students only; each student's
`CourseEnrollment` is updated to the batch's course. Removal nulls `student.batchId`
and the matching enrollment's `batchId`.

**Deletion cascade** (`batch.service.ts:206-231`): deletes the batch's assignments
and their submissions, attendance, chat messages and enrollments; unlinks
announcements (`batchId = null`); unassigns all students.

### 2.5 Courses, modules and lessons

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/courses` | `listCourses` |
| POST | `/admin/courses` | `createCourse` |
| GET | `/admin/courses/:id` | `getCourse` (modules + lessons tree) |
| PATCH | `/admin/courses/:id` | `updateCourse` |
| DELETE | `/admin/courses/:id` | `deleteCourse` |
| POST | `/admin/courses/:courseId/modules` | `createModule` |
| PATCH | `/admin/modules/:id` | `updateModule` |
| DELETE | `/admin/modules/:id` | `deleteModule` |
| POST | `/admin/modules/:moduleId/lessons` | `createLesson` |
| PATCH | `/admin/lessons/:id` | `updateLesson` |
| DELETE | `/admin/lessons/:id` | `deleteLesson` |
| POST | `/admin/lessons/:id/file` | `uploadLessonFile` (`file`) |
| POST | `/admin/lessons/:id/video` | `uploadLessonFile` (`video`) |

**Validation** (`index.schema.ts:145-171`)

- Course: `title` and `code` required; optional `description`, `color`.
- Module: `title` required; optional `description`, `order` (auto = module count + 1).
- Lesson: `title` required; optional `description`, `videoUrl`, `duration`, `order`
  (auto = lesson count + 1), `isPublished` (default `true`).

**Rules**: creating a course generates a unique slug from the title and rejects a
duplicate code/slug with 409; a course with attached batches cannot be deleted
(400, `course.service.ts:30-103`). Module/lesson deletes have no explicit child
cleanup in the service. Uploads are stored via `storeUpload` and attached as
`attachmentUrl` / `attachmentName` / `contentType` on the lesson; with Cloudinary
unconfigured, files land in local `./uploads`.

### 2.6 Attendance

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/attendance` | With `batchId` (+ optional `date`): per-student records for that batch/day; otherwise today's summary |
| POST | `/admin/attendance` | `markAttendance` (upsert a day's records) |
| GET | `/admin/attendance/students/:id` | `getStudentAttendance` (history, optional `month`) |

`markAttendance` body (`index.schema.ts:174-191`): `batchId`, `date`,
`records: [{ studentId, status, remarks? }]` with at least one record; status is
`PRESENT | ABSENT | LATE | LEAVE`.

**Rules** (`attendance.service.ts:14-99`): every student must belong to the batch;
existing records for the same student/day are updated, new ones created; ABSENT/LATE
students receive an ATTENDANCE_ALERT notification; a MARK_ATTENDANCE activity is logged.
The admin endpoint derives `mentorId` from the batch and records the acting admin as
`markedById` (`admin.controller.ts:243-253`).

### 2.7 Assignments

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/assignments` | `listAssignments` (paginated) |
| POST | `/admin/assignments` | `createAssignment` |
| GET | `/admin/assignments/:id` | `getAssignment` (with submissions) |
| PATCH | `/admin/assignments/:id` | `updateAssignment` |
| DELETE | `/admin/assignments/:id` | `deleteAssignment` |

Fields (`index.schema.ts:202-216`): `title` (required), `description`, `instructions`,
`maxMarks` (default 100), `dueDate` (required), `lateSubmissionAllowed` (default false),
`batchId` (required), `courseId` (defaults to the batch's course), `status`
(default `PUBLISHED`), `attachmentUrl`, `attachmentName`.

**Rules**: `mentorId` is mandatory in the admin controller (400 if missing) because
assignments are attributed to a mentor (`admin.controller.ts:273-281`). Creation
notifies all students in the batch and logs a CREATE activity
(`assignment.service.ts:52-95`). Grading itself lives in the mentor module; the admin
module only manages assignment definitions and reports on submissions.

### 2.8 Announcements

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/announcements` | `listAnnouncements` (role/user-aware, paginated) |
| POST | `/admin/announcements` | `createAnnouncement` |
| PATCH | `/admin/announcements/:id` | `updateAnnouncement` |
| DELETE | `/admin/announcements/:id` | `deleteAnnouncement` |

Fields (`index.schema.ts:229-238`): `title`, `content` (both required), `target`
(`ALL|BATCH|STUDENT`, default `ALL`), `batchId`, `studentId`, `scheduledAt`.

**Rules** (`announcement.service.ts:61-129`): target batch/student must exist; a
future `scheduledAt` delays `publishedAt` and suppresses immediate notifications;
otherwise all active users (ALL), students of the batch (BATCH) or the single student
(STUDENT) are notified. Updates may change `isActive`.

### 2.9 Reports & exports

| Endpoint | Report | Filters |
| --- | --- | --- |
| `/admin/reports/attendance` | Attendance Report | `batchId`, `from`, `to` |
| `/admin/reports/performance` | Student Performance Report | `batchId` |
| `/admin/reports/assignments` | Assignment Report | `batchId` |
| `/admin/reports/batches` | Batch Report | — |
| `/admin/reports/mentors` | Mentor Report | — |

Every report supports `?format=json|csv|xlsx|pdf` (`admin.controller.ts:331-408`).
JSON returns `{ success, data: { title, generatedAt, filters/filter, count/total, rows } }`;
other formats stream a file named `eduflow-<name>-YYYY-MM-DD.<ext>`.

Report contents (`report.service.ts`):

- **Attendance** — one row per record (date, student, batch, status, remarks) plus a
  status-count `summary` and `total`.
- **Performance** — per student: admission number, batch, average marks, assignments
  submitted, attendance % and total attendance days.
- **Assignments** — per assignment: batch, max marks, due date, submission/graded
  counts, submission rate, average marks.
- **Batches** — per batch: course, mentor, status, capacity, student/assignment counts,
  attendance %, average marks.
- **Mentors** — per mentor: email, department, batches, students, assignments created,
  submissions graded, attendance marked.

### 2.10 Settings

| Method | Endpoint | Function |
| --- | --- | --- |
| GET | `/admin/settings` | `getSettings` |
| PUT | `/admin/settings` | `updateSettings` |

Stored as one JSON document with id `default` (`backend/prisma/schema.prisma:349`).
Defaults (`settings.service.ts:4-12`): `instituteName: "EduFlow Institute"`, `logo: null`,
`address: ""`, `theme: "light"`, `academicYear: <current year>`, `semester: "Semester 1"`,
`holidays: []`. First read creates the row; PUT replaces the whole document
(React sends all fields except `logo`).

### 2.11 Activity logs

`GET /admin/activity-logs?page=&limit=` returns newest-first `ActivityLog` entries with
the acting user's first/last name, role and email, plus
`meta: { page, limit, total, totalPages }` (`admin.controller.ts:425-442`). `limit` is
clamped to 1–100 (default 20). Logged activity types: `LOGIN`, `LOGOUT`, `CREATE`,
`UPDATE`, `DELETE`, `UPLOAD`, `MARK_ATTENDANCE`, `SUBMIT_ASSIGNMENT`, `GRADE_ASSIGNMENT`,
`ENROLL`, `RESET_PASSWORD` (`backend/src/constants/enums.ts:79-91`). Deletions by
admin keep the action text but null the user reference when that user is deleted.

---

## 3. React admin UI (`frontend/src/pages/admin/`)

| Route | Page | Capabilities |
| --- | --- | --- |
| `/admin` | `AdminDashboardPage` | 4 stat cards (Students/Mentors/Batches/Courses, each links to its list), student roster preview (attendance %, next action), quick actions (Add Student, Create Batch, New Course, Ledger Export), operational audit log preview (6 entries), institution-health bars (submission %, grading %, today's attendance) |
| `/admin/students` | `AdminStudentsPage` | Search (300 ms debounce) + status/batch/gender filters, 10-row paginated table (avatar, name, email, batch, attendance %, progress bar, next action), create/edit dialog with all fields above, batch-assign dialog, reset-password dialog (≥8 chars), activate/suspend toggle, delete confirmation |
| `/admin/mentors` | `AdminMentorsPage` | Searchable/paginated mentor list, create/edit dialog (name, email, password/phone, department, qualification, subjects), reset-password dialog, delete confirmation |
| `/admin/batches` | `AdminBatchesPage` | Search/status filters, paginated batch table, create/edit dialog (name, course, mentor, dates, capacity, status, description, class-day pills, class time), detail view with student list, assign-students picker, remove-student action, delete confirmation |
| `/admin/courses` | `AdminCoursesPage` | Course CRUD dialogs; expandable course detail with module and lesson CRUD, ordering, publish flag, lesson file upload, delete confirmations. A course with batches cannot be deleted (server-enforced) |
| `/admin/announcements` | `AdminAnnouncementsPage` | Searchable/paginated list, create/edit dialog (title, content, target ALL/BATCH/STUDENT, target selector, scheduled date-time), delete confirmation |
| `/admin/reports` | `AdminReportsPage` | 5 tabs (Attendance, Performance, Assignments, Batches, Mentors); batch/date filters; on-screen tables with colour-coded percentages; CSV, Excel and PDF export buttons that request `format=` with `responseType: "blob"` and trigger a browser download |
| `/admin/activity` | `AdminActivityLogsPage` | Paginated (20) audit table with client-side text filter over description/type/user, IP or "System", relative timestamps |
| `/admin/settings` | `AdminSettingsPage` | Edit institute name, address, academic year, semester and holidays (one `YYYY-MM-DD` per line); save via PUT |
| `/admin/profile` | `ProfilePage` | Shared profile page (change password, edit profile, server URL config on Flutter) |

Shared UI primitives: `DataTable`, `Pagination`, `SearchInput`, `ConfirmDialog`,
`StatusBadge`, `StatCard`, `PageHeader`, `ErrorState`, `EmptyState`, `PageLoader`.

---

## 4. Flutter admin UI (`mobile/lib/`)

- Repository: `AdminRepository` (`repos/admin_repository.dart`) wraps dashboard,
  student CRUD/status/batch/password, mentor CRUD/password/delete, batch CRUD and
  student assignment/removal, course list, and announcement list. Lists use
  `limit=20` (students) or `limit=100` (mentors, batches, courses, all students).
- Screens:
  - `AdminHomeScreen` — "Admin workspace" hero, 4 tappable stat cards (Active
    students, Mentors, Active batches, Courses), "This week" metrics (attendance
    records today, submission rate, grading rate), recent activity, upcoming
    assignments, announcements; pull-to-refresh.
  - `AdminStudentsScreen` — searchable roster (page 1 only, no pagination controls);
    create, status toggle, batch assignment and password reset flows. No edit/delete UI.
  - `AdminBatchesScreen` — 3 tabs: Batches, Mentors, Courses; batch create/edit
    dialog with mentor/course selectors; shared `BatchDetailScreen` for student
    management; mentor create/edit form with optional password reset; Courses tab
    is a read-only catalog.
- Navigation: `AppShell` role tabs = Overview, Students, Mentors, Batches, Profile
  (`screens/shell.dart:96-166`). "Mentors" opens the batches screen on its mentor tab.
- Server URL can be changed in Profile → Server URL; Flutter web defaults to
  `http://localhost:5000/api` on web / `10.0.2.2:5000` on Android emulator, or a
  compile-time `--dart-define=EDUFLOW_API_URL=...` value.

Note: the Flutter admin does **not** expose reports/export, activity logs, settings,
course/module authoring, announcements management or attendance marking — those are
React-web-only.

---

## 5. Data model (admin-relevant Prisma models)

| Model | Key fields |
| --- | --- |
| `User` | `email` (unique), `passwordHash`, `role`, `status`, `firstName`, `lastName`, `phone`, `address`, `profileImage`, `refreshToken`, `lastLoginAt` |
| `Student` | `userId`, `admissionNumber` (unique), parent/guardian fields, `dateOfBirth`, `gender`, `batchId` |
| `Mentor` | `userId`, `department`, `qualification`, `experience`, `subjects` (JSON) |
| `Batch` | `name`, `code` (unique), `courseId`, `startDate`, `endDate`, `capacity`, `status`, `description`, `mentorId`, `classDays[]`, `classTime` |
| `Course` | `title`, `slug` (unique), `code` (unique), `description`, `thumbnail`, `color` |
| `Module` → `Lesson` | `courseId`, `title`, `order`; lesson has `videoUrl`, `videoProvider` (DIRECT/GOOGLE_DRIVE/YOUTUBE), `attachmentUrl/Name`, `contentType`, `duration`, `isPublished` |
| `Student` → `FeePayment` | `amount`, `method`, `reference`, `note`, `paidAt`, `recordedById` |
| `Student` + `Module` → `ModuleAccessOverride` | `allowed`, `reason`, `createdAt/updatedAt` |
| `Attendance` | `batchId`, `studentId`, `mentorId`, `markedById`, `date`, `status`, `remarks` |
| `Assignment` / `AssignmentSubmission` | batch/course/mentor, `title`, `maxMarks`, `dueDate`, `lateSubmissionAllowed`, `status`; submission has `marks`, `feedback`, `status`, `gradedByMentorId` |
| `Announcement` | `authorId`, `title`, `content`, `target`, `batchId`, `studentId`, `scheduledAt`, `publishedAt`, `isActive` |
| `ActivityLog` | `userId` (nullable), `type`, `action`/`description`, `ip`, `createdAt` |
| `Settings` | `id = "default"`, `data` (JSON) |

Full schema: `backend/prisma/schema.prisma`. Enums: `backend/src/constants/enums.ts`.

---

## 6. Known caveats / implementation notes

- **Initial passwords**: when no password is supplied, the user's **phone number**
  is the initial password (student ≥8 chars enforced by Zod; mentor ≥6).
- **Email delivery is optional**: if SMTP is not configured, welcome/reset emails
  are skipped locally but the account is still created/updated.
- **Assignment creation requires a mentor**: `mentorId` is not part of the Zod
  assignment schema but is checked in the admin controller; omitting it returns 400.
- **Reports use raw row data**: `submissionRate` in the assignment report is 100 when
  any submission exists, 0 otherwise — it is not a count/student ratio.
- **Settings PUT is a full replace**: always send the complete settings object.
- **CORS**: local Flutter web must run on an origin listed in `CORS_ORIGINS`
  (`http://localhost:19010` is included in `.env.example` and `backend/.env`).
- **Local database**: requires a MongoDB replica set (`rs0`) — see `README.md` and
  `HANDOFF.md`; Vercel uses MongoDB Atlas and is unaffected by local DB outages.
