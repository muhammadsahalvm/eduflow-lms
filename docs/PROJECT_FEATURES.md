# EduFlow LMS — All Modules & Every Feature

> A shareable reference: if someone asks *"what does this product do?"*, this
> document lists every feature in every module, across all three surfaces
> (REST API, React web app, Flutter mobile/web app) and all three roles
> (Admin, Mentor, Student).

---

## 1. What is EduFlow LMS?

EduFlow LMS is a modern **Learning Management System** with role-based
dashboards for **Admin**, **Mentor**, and **Student**. One backend serves
three frontends:

| Surface | Tech | Where it runs |
| --- | --- | --- |
| **Backend API** | Node.js, Express 4, TypeScript, Prisma ORM + MongoDB, JWT auth | `/api` (Vercel/Render) |
| **Web dashboard** | React 19, Vite, TypeScript, Tailwind CSS 4, Base UI | `/` |
| **Mobile app** | Flutter (Android / iOS / web) — one codebase, all 3 roles | `/mobile/` + App Store builds |
| **API docs** | Swagger UI | `/api/docs` (disabled in production via `API_DOCS_ENABLED`) |

**Demo accounts (seeded):**

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@eduflow.app` | `Admin@123` |
| Mentor | `mentor.john@eduflow.app` | `Mentor@123` |
| Student | `student.alice@eduflow.app` | `Student@123` |

Live deployment: `https://eduflow-lms-gamma-two.vercel.app`

---

## 2. Module map (at a glance)

| Module | Admin | Mentor | Student |
| --- | :-: | :-: | :-: |
| Dashboard | ✅ | ✅ | ✅ |
| Students | ✅ manage all | ✅ view assigned | ✅ (self) |
| Mentors | ✅ manage | ✅ profile | — |
| Batches | ✅ manage | ✅ view assigned | ✅ view own |
| Courses, Modules, Lessons | ✅ author | ✅ track progress | ✅ learn |
| Attendance | ✅ mark/view | ✅ mark/view | ✅ view |
| Assignments | ✅ define | ✅ create & grade | ✅ submit |
| Announcements | ✅ manage | ✅ manage | ✅ view |
| Messaging | — | ✅ batch chat | ✅ batch chat |
| Fees & Payments | ✅ manage | — | ✅ view own |
| Module Access (paywall) | ✅ override | — | ✅ view state |
| Reports & Exports | ✅ full | ✅ per-batch | — |
| Notifications | ✅ | (generated) | ✅ |
| Activity / Audit Logs | ✅ | — | — |
| Settings | ✅ | — | — |
| Profile & Password | ✅ | ✅ | ✅ |

---

## 3. Authentication & Account module

Available to all roles on all surfaces (`/api/auth/*`).

| Feature | Details |
| --- | --- |
| Login | Email + password with optional **remember me** (longer-lived refresh token); rate-limited (`authLimiter`) |
| Token refresh | `POST /auth/refresh` exchanges a refresh token for a new access token; invalid/expired refresh tokens are revoked |
| Logout | Revokes the refresh token |
| Forgot password | Requests a reset link (rate-limited; account existence is not revealed) |
| Reset password | Sets a new password with the emailed token |
| Change password | Authenticated: current password + new password |
| Session (`/auth/me`) | Returns the signed-in user + role; the app routes navigation from `me.role` |
| Profile API (`/api/common`) | Update first/last name, phone, address; upload profile picture |
| Global search | `GET /api/search` across the system |
| Security | JWT access tokens, role middleware on every route, Zod validation (422 on invalid input), bcrypt password hashing |

**Client behaviour:** tokens persisted with `shared_preferences` (mobile/web)
so a reload keeps you signed in; a 401 automatically tries one refresh-token
retry before signing out.

---

## 4. Admin module

Full detail lives in [`ADMIN_FEATURES.md`](ADMIN_FEATURES.md) and
[`ADMIN_MODULE.md`](ADMIN_MODULE.md). Overview:

### 4.1 Dashboard
- Institution-wide stats: active students, active mentors, active batches, courses, today's attendance
- **Submission rate**, **grading rate** (last 30 days)
- Charts: students joined per month (6 months), attendance trend (14 days)
- Feeds: recent activity (last 10), upcoming announcements (5), upcoming assignments (5)
- Quick actions: add student, create batch, new course, export fee ledger

### 4.2 Students
- Search, status/batch/gender filters, pagination
- **Create** (auto admission number `EDF-YYYY-NNNN`, welcome email), **view**, **edit**, **delete** (full cascade)
- Activate / suspend / deactivate (student notified)
- Assign / unassign batch (capacity-checked, enrollment auto-synced)
- Reset password (forces re-login)
- Profile picture upload
- Detail view: per-student attendance %, progress, next action, fee ledger, module access

### 4.3 Mentors
- Search + pagination; create (welcome email), view, edit, delete (batches detached, attendance reassigned)
- Reset password, profile picture
- Performance stats: batches, students, assignments created, graded submissions, average marks given

### 4.4 Batches
- CRUD with search/status filters; auto-generated unique code when omitted
- Fields: course, mentor, dates, **capacity** (1–500), status, description, **class days + class time**
- Assign / remove students (capacity-checked), batch detail with analytics (occupancy, attendance, marks)

### 4.5 Courses, Modules, Lessons
- Course CRUD (title, code, unique slug, description, color; cannot delete a course attached to batches)
- Module CRUD with ordering
- Lesson CRUD: title, description, video, duration, ordering, **publish toggle**
- Lesson **file upload** and **video upload**

### 4.6 Attendance
- Today's summary, batch + date view, mark/update attendance
- Statuses: **PRESENT, ABSENT, LATE, LEAVE** (+ remarks)
- Per-student history with month filter
- Automatic **absent/late notifications** to students; activity logged

### 4.7 Assignments
- CRUD with search/pagination
- Fields: batch, course, mentor, max marks, due date, **late-submission allowance**, publish status, attachment
- Auto-notifies all students in the batch

### 4.8 Announcements
- CRUD (paginated); targeting: **Everyone / Batch / Individual student**
- **Scheduled publishing**, active toggle, automatic notifications when published

### 4.9 Fees & Payments (institution-wide)
- Set a student's **total fee** at joining or later
- **Record payments**: cash, UPI, card, bank transfer, cheque, other — with reference, note, date
- Student ledger: total paid, remaining balance, status (paid / partial / unpaid)
- Institution overview: total agreed, collected, outstanding, paid/partial/unpaid counts; searchable/filterable list
- Automatic student notification + audit log on every fee/payment change

### 4.10 Module Access Control (fee paywall)
- See every course module with its effective access state per student
- **Grant / deny individual modules** (overrides fee rule), bulk-save changes, reset to fee default
- Fee-based unlocking: full payment unlocks every module automatically
- Students always see module titles; **lesson content/videos are locked** until fees cleared or access granted

### 4.11 Reports & Exports
| Report | Filters |
| --- | --- |
| Attendance | batch, from, to |
| Student Performance | batch |
| Assignments | batch |
| Batches | — |
| Mentors | — |
- Export formats: **CSV, Excel (xlsx), PDF** + JSON
- Color-coded percentages on screen; files named `eduflow-<report>-YYYY-MM-DD.<ext>`

### 4.12 Settings
- Institute name, address, academic year, semester, **holidays**, theme, logo

### 4.13 Activity / Audit Logs
- Paginated trail of every action: LOGIN, LOGOUT, CREATE, UPDATE, DELETE, UPLOAD, MARK_ATTENDANCE, SUBMIT_ASSIGNMENT, GRADE_ASSIGNMENT, ENROLL, RESET_PASSWORD
- Actor (name/role/email), IP, timestamp; system actions tracked too

---

## 5. Mentor module

### 5.1 Dashboard
- Stats: my batches, total students, **today's attendance marked**, **pending review count**, upcoming assignments
- Batch cards with **course progress %** per batch
- Today's / next class slots from the batch schedule
- Upcoming assignments (next 5) + recent announcements

### 5.2 Batches & Students
- List of assigned batches (course, student count, assignment count)
- Batch detail with all students (admission number, contact, avatar)
- Student detail: full profile, attendance history, submissions, marks
- **Lesson progress tracking**: mark each lesson **completed (or % progress)** for each student — course completion is mentor-recorded

### 5.3 Attendance
- Pick batch + date → editable sheet (PRESENT / ABSENT / LATE / LEAVE + remarks)
- **Save a day's attendance in one batch** (upsert)
- Per-student attendance history (month filter); absent/late students auto-notified

### 5.4 Assignments & Grading
- List my assignments (with submission counts); create / edit / delete
- Create: title, description, instructions, max marks, due date, late-submission flag, batch, attachment upload
- Submissions inbox with status badges (Submitted / Approved / Rejected)
- **Grade each submission** (marks + feedback); grade notifications go to the student

### 5.5 Announcements
- Create / edit / delete notices; target Everyone or a specific batch; scheduled publishing; auto-notifications

### 5.6 Messaging
- **Batch chat**: send messages to all students in a batch, or targeted recipients
- Students notified of new batch messages; reads last 100 messages

### 5.7 Reports
- Per-batch report of their students: attendance %, average marks, assignments submitted, course progress

---

## 6. Student module

### 6.1 Dashboard (Home)
- Today's / next class from the schedule, upcoming assignments, recent announcements
- **Progress summary**: attendance %, marks (recent graded submissions), course progress per enrolled course
- Fee summary (paid / balance / status)
- Featured / explore courses + quick links

### 6.2 Courses
- **My Courses**: enrolled courses with progress bars, completed/total lessons
- Course detail: modules → lessons (**read-only**, completion is mentor-recorded); locked lessons hide video/content until module access granted
- **Explore**: course catalogue with preview video, module/lesson counts, enrolled-student count, enrolled/not-enrolled state
- Course **preview** (media omitted until enrolled) + **"express interest"** in a course

### 6.3 Fees (My Fees)
- Total fee, total paid, remaining balance, status (paid / partial / unpaid)
- Full **payment history** (amount, method, reference, date)
- **Module access note**: shows which modules are unlocked/locked

### 6.4 Attendance
- Personal attendance history (month filter) with PRESENT/ABSENT/LATE/LEAVE counts and %
- Attendance heatmap / daily record

### 6.5 Assignments
- List of assignments for my batch (status, due date, max marks)
- Assignment detail + **submit** with text content and/or **file upload**
- Submitted state, marks + feedback once graded

### 6.6 Announcements & Notifications
- Announcements targeting me (Everyone / my batch / me only)
- **Notifications centre**: list, mark single read, mark **all read**, unread count — auto-generated on attendance alerts, assignment publish, grading, messages, fee changes

### 6.7 Messaging
- **Batch chat**: read messages from mentors/students; send new ones (mentor notified)

---

## 7. Feature availability across surfaces

| Feature | API | React Web | Flutter (phone) |
| --- | :-: | :-: | :-: |
| Login / refresh / logout / passwords / profile | ✅ | ✅ | ✅ |
| Admin dashboard | ✅ | ✅ | ✅ |
| Admin students (create, status, batch, reset pwd) | ✅ | ✅ full | ✅ (no edit/delete UI) |
| Admin mentors | ✅ | ✅ full | ✅ subset |
| Admin batches | ✅ | ✅ full | ✅ |
| Courses / modules / lessons authoring | ✅ | ✅ | ❌ (read-only catalog) |
| Admin attendance marking | ✅ | ✅ | ❌ |
| Admin assignments | ✅ | ✅ | ❌ |
| Admin announcements | ✅ | ✅ | ❌ |
| Fees & payments | ✅ | ✅ | ✅ (mobile admin: set fee, record payment) |
| Module access control | ✅ | ✅ | ✅ |
| Reports & exports | ✅ | ✅ | ❌ |
| Activity logs | ✅ | ✅ | ❌ |
| Settings | ✅ | ✅ | ❌ |
| Mentor dashboard / batches / students | ✅ | ✅ | ✅ |
| Mentor attendance sheet | ✅ | ✅ | ✅ |
| Mentor assignments + grading | ✅ | ✅ | ✅ |
| Mentor lesson-progress tracking | ✅ | ✅ | ✅ |
| Mentor announcements | ✅ | ✅ | ✅ |
| Mentor messaging | ✅ | ✅ | ❌ (mobile) |
| Mentor reports | ✅ | ✅ | ✅ (mobile) |
| Student dashboard / courses / explore | ✅ | ✅ | ✅ |
| Student fees + payments history | ✅ | ✅ | ✅ |
| Student attendance | ✅ | ✅ | ✅ |
| Student assignments + submit | ✅ | ✅ | ✅ |
| Student announcements | ✅ | ✅ | ✅ (via Home) |
| Student notifications | ✅ | ✅ | ✅ (sheet) |
| Student messaging | ✅ | ✅ | ❌ (mobile) |
| Fee paywall lock on lessons | ✅ (API) | ✅ | ✅ |

---

## 8. Cross-cutting platform features

- **Role-based access everywhere**: API middleware (`authenticate` + `authorize`), React route guards, Flutter shell tabs — all derived from the signed-in role.
- **Responsive envelope API**: `{ success, data, meta(pagination) }`; Zod validation; consistent error shape with status codes (400/401/403/404/409/422).
- **Notifications engine**: created on attendance alerts, assignment publish/grading, messages, fee changes, announcements, password resets. Read/read-all per user.
- **Audit trail**: every meaningful action writes an `ActivityLog` with actor, IP, timestamp.
- **Media handling**: local upload storage with pluggable **Cloudinary** for durable production uploads; lesson videos support **direct / Google Drive / YouTube** (embed URLs generated by the backend).
- **Schedules**: batch `classDays[]` + `classTime` power the "today's/next class" widgets for mentors & students.
- **Settings**: single institute-wide configuration document (name, logo, address, theme, academic year, semester, holidays).
- **Rate limiting** on auth endpoints; **health probes** (`/live`, `/ready`, aggregate `/health`).
- **CI/CD**: GitHub Actions (lint, test, build); Codemagic TestFlight workflow for iOS; Vercel + Render deployment blueprints; dependabot updates.

---

## 9. Where each module lives in the code

| Module | API | Web UI | Mobile UI |
| --- | --- | --- | --- |
| Auth | `backend/src/routes/auth.routes.ts` | `frontend/src/pages/auth/` | `mobile/lib/screens/login_screen.dart` |
| Profile | `backend/src/routes/common.routes.ts` | `frontend/src/pages/shared/ProfilePage.tsx` | `mobile/lib/screens/shared/profile_screen.dart` |
| Admin | `backend/src/routes/admin.routes.ts` | `frontend/src/pages/admin/` | `mobile/lib/screens/admin/` |
| Mentor | `backend/src/routes/mentor.routes.ts` | `frontend/src/pages/mentor/` | `mobile/lib/screens/mentor/` |
| Student | `backend/src/routes/student.routes.ts` | `frontend/src/pages/student/` | `mobile/lib/screens/student/` |
| Shared tables/models | `backend/prisma/schema.prisma`, `backend/src/constants/enums.ts` | `frontend/src/lib/types.ts` | `mobile/lib/models/models.dart` |

---

*See also: [`ADMIN_FEATURES.md`](ADMIN_FEATURES.md) (admin feature list),
[`ADMIN_MODULE.md`](ADMIN_MODULE.md) (admin deep-dive incl. API reference and
data model), `README.md` (setup + deployment), `HANDOFF.md` (live URLs,
demo logins, verified flows).*
