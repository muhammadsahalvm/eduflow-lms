# Changelog

All notable changes to EduFlow LMS.

## [Unreleased]

### Added
- One-command local bootstrap (`npm run setup`, `npm run setup:dev`): installs
  workspaces, generates `backend/.env` JWT secrets, starts a local MongoDB
  replica set when needed, syncs the Prisma schema, seeds demo accounts, and
  optionally launches the API + web app. Documented in `README.md` and
  `HANDOFF.md`.
- Admin-managed student IDs: the admission number is editable when creating or
  editing a student on web and mobile, and displayed on student records.
- Quick student status changes (`Active`, `On hold`, `Discontinued`) from the
  admin students table, the student detail page, and the mobile admin screens.
- Career milestones on every course: Project Presentation, Mock Interview,
  Career Evaluation Program and Internship are provisioned after normal
  lessons and surfaced in the admin course manager, student course view and
  mobile app.
- Lesson video and file uploads for admins (MP4 up to 200 MB, Drive/YouTube
  links, PDFs/documents/images). Students can watch the video and open the
  attachment lesson by lesson on web and mobile.
- Animated Lucide icons (`flutter_lucide_animated`) across the mobile app:
  role navigation tabs animate on selection, and login, dashboard stats,
  quick actions, lesson rows, empty states and notifications use themed
  animated icons.

### Changed
- Student course pages now play admin-uploaded videos inline and list the
  attached resources for each unlocked lesson.
- Mobile navigation, theme and shared widgets refreshed across all roles.

### Added (previous)
- Mentor reports page (`/mentor/reports`): aggregate report table of all
  students across the mentor's batches (attendance %, average marks,
  submissions, course progress) with search and batch filters, plus a full
  per-student report dialog (personal info, assignment results, attendance
  history) backed by a new `GET /mentor/reports` endpoint.
- Student profile page (`/student/profile`): cover-style profile with personal
  and academic details (attendance, marks, course progress, recent results and
  attendance) backed by a new `GET /student/me` endpoint.

## [1.0.0] - 2026-08-01

### Added
- Admin module: full CRUD management for students, mentors, batches (with
  student assignment), courses (with module/lesson manager), assignments,
  announcements, attendance, activity logs, and app settings.
- Shared admin UI infrastructure: paginated `useListData` hook, `StatusBadge`
  component, and domain types.
- Backend admin REST API supporting the admin pages.
- Production deployment setup:
  - `render.yaml` blueprint (Render web service, free plan).
  - Same-origin-aware CORS handling and static/SPA serving of the built React
    app from the Express API in production (`backend/src/app.ts`).
  - Root `start` and `postinstall` (Prisma generate) scripts.
  - `.env.example` documenting all environment variables.
  - `README.md` with local dev + Render/Atlas deploy instructions.

### Changed
- Fixed admin announcements listing returning an empty result when no
  `target` query is supplied.
- Replaced the fixed-origin CORS middleware with a middleware that also allows
  same-origin requests (required for same-origin production hosting).

### Fixed
- Backend: announcements service early-return for admin listing.
- Backend: health check route was mounted as `/api/health/health`; now served
  at `/api/health` (used by Render's health check).
- Backend: `tsconfig.json` `rootDir`/`include` produced output at
  `dist/src/index.js`, breaking `npm run start` (`node dist/index.js`); the
  build now emits to `dist/index.js` as the `start`/`main` paths expect.
