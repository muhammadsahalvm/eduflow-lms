# EduFlow LMS — Handoff / Clone Guide

This is the single source of truth for another PC or another OpenCode session.
It records the live deployment, demo logins, build/deploy commands, role flows,
API quirks, and the final validated state.

> **Security note:** real secrets are intentionally **not** in Git. Vercel,
> MongoDB Atlas, Cloudinary, SMTP, App Store Connect, and iOS signing secrets
> must be supplied from your own secure storage. Only demo accounts and
> non-secret project metadata are documented here.

---

## 1. Repository and live deployment

| Item | Value |
| --- | --- |
| GitHub repo | `https://github.com/sanjayksanthosh/eduflow-lms.git` |
| Branch | `main` |
| Vercel project | `eduflow-lms` |
| Vercel scope/team | `sanjayksanthoshs-projects` |
| Production alias | `https://eduflow-lms-gamma-two.vercel.app` |
| Last verified deployment | `https://eduflow-ppjcrowhz-sanjayksanthoshs-projects.vercel.app` |
| Last verified deployment ID | `dpl_4YuyvbwAyKj71V796V3sQUZJa1Cj` |
| Git integration on Vercel | **Not connected** — deploy from repo root with the Vercel CLI |
| Deployment protection | Disabled |
| Inspector | `https://vercel.com/sanjayksanthoshs-projects/eduflow-lms/4YuyvbwAyKj71V796V3sQUZJa1Cj` |

Single-origin routing:

| Path | Surface |
| --- | --- |
| `/` | React web dashboard |
| `/mobile/` | Flutter web app (Admin, Mentor, Student in one app) |
| `/api/*` | Express REST API |
| `/api/docs` | Swagger UI |
| `/api/health` | Health check |

Health response is raw JSON, not wrapped in `{ success, data }`:

```json
{ "status": "ok", "uptime": 8.19, "timestamp": "2026-11-29T23:37:00.000Z", "database": "up" }
```

---

## 2. Demo logins

Use these on either React (`/`) or Flutter web (`/mobile/`):

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@eduflow.app` | `Admin@123` |
| Mentor | `mentor.john@eduflow.app` | `Mentor@123` |
| Student | `student.alice@eduflow.app` | `Student@123` |

API login details:

- Endpoint: `POST /api/auth/login`
- Body key is **`identifier`**, not `email`. `{ "email": "..." }` returns 422.
- Example:

```json
{ "identifier": "student.alice@eduflow.app", "password": "Student@123" }
```

Production demo data created during QA:

- Assignment `Browser test assignment` (id `6b0caf1600330294412e9a18`), due 1 Dec 2026.
- Student submitted it; submission is visible in mentor grading.
- Orientation review was graded `18/20` and shows as approved.
- Attendance record: 29 Nov 2026, Present.
- Batches: `Demo Morning Cohort` (`EDF-DEMO-A`) and a second demo batch.
- notifications exist for the student account.

---

## 3. Fresh PC quick start

### Frontend only (uses live Vercel backend)

If the goal is only to run the React web app on another PC, copy/clone the
`frontend/` folder and run:

```bash
cd frontend
npm install
npm run dev
```

Open http://localhost:5173. The frontend is configured through
`frontend/.env` with:

```env
VITE_API_URL=https://eduflow-lms-gamma-two.vercel.app/api
```

No local backend or MongoDB is needed for this mode. `VITE_API_URL` is a public
client-side URL, not a secret. If the deployed backend rejects browser requests
from a new dev origin, add that origin to the Vercel backend `CORS_ORIGINS`.

### Full stack (local backend + local DB)

Prerequisites on the new machine: Node.js 20+ and npm 10+. If MongoDB is not
already running, install Docker Desktop; the setup script starts a local
replica set automatically.

```bash
git clone https://github.com/sanjayksanthosh/eduflow-lms.git
cd eduflow-lms
npm run setup:dev
```

`npm run setup:dev` does the following and is safe to re-run:

1. Verifies the Node.js version.
2. Creates `backend/.env` from `.env.example` and generates unique JWT secrets.
3. Installs the backend + frontend workspaces (`npm install`).
4. Generates the Prisma client.
5. Syncs the schema (`npm run db:push`); if the configured database is
   unreachable and Docker exists, it runs `docker compose up -d` and points
   `DATABASE_URL` at the local replica set.
6. Seeds the demo accounts.
7. Starts the API on `:5000` and the React app on `:5173`.

Run `npm run setup` for install/seed only, then `npm run dev` to start later.
Both accept `--skip-install`, `--skip-seed`, `--install` and `--dev`.

For local full-stack dev, set `frontend/.env` to
`VITE_API_URL=http://localhost:5000/api` before starting Vite.

Flutter mobile is separate: see `README.md` → "Flutter app" and pass the API URL
with `--dart-define=EDUFLOW_API_URL=http://localhost:5000/api`.

---

## 4. Secrets and external access — NOT in Git

The clone will contain code, docs, and the prebuilt Flutter bundle. It will
**not** contain live credentials. To run/deploy, obtain these from your own
secure store or the Vercel/MongoDB dashboards.

### Required environment variables

Template: [`vercel.env.example`](vercel.env.example). Local template:
[`.env.example`](.env.example).

| Variable | Purpose |
| --- | --- |
| `DATABASE_URL` | MongoDB Atlas SRV connection string; must be a replica set |
| `JWT_ACCESS_SECRET` | Access-token signing secret |
| `JWT_REFRESH_SECRET` | Refresh-token signing secret |
| `JWT_ACCESS_EXPIRES_IN` | Usually `15m` |
| `JWT_REFRESH_EXPIRES_IN` | Usually `7d` |
| `CORS_ORIGINS` | Comma-separated deployed URLs/custom domains |
| `CLIENT_URL` | Deployed app URL |
| `API_URL` | Deployed URL + `/api` |
| `EDUFLOW_TIMEZONE` | Class-schedule timezone, default `Asia/Kolkata` |

Optional:

- `CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET`,
  `CLOUDINARY_UPLOAD_PRESET` — persisted uploads. Local `uploads/` is ephemeral
  on Vercel.
- `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `MAIL_FROM` — email.
- `RATE_LIMIT_WINDOW_MS`, `RATE_LIMIT_MAX`, `LOGIN_RATE_LIMIT_MAX`.

Generate JWT secrets with:

```bash
node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
```

Never commit `.env`, `.env.*`, Vercel tokens, Atlas URLs with passwords, Apple
`.p8` keys, or `ios_distribution_private_key.pem`. These are covered by
`.gitignore`.

### Vercel CLI access on a new PC

```bash
npm i -g vercel@latest
vercel login
vercel link
```

If using a token from secure storage:

```bash
vercel link --yes --token "$VERCEL_TOKEN"
vercel deploy --prod --yes --token "$VERCEL_TOKEN"
```

On the machine used for this handoff, `node` was not on PATH; Node was at
`C:\Users\Dragneel\Tools\node-v22.23.5-win-x64`, and `npx.cmd vercel --prod --yes`
was used with that directory prepended to PATH. On another PC, use its own
Node.js 20+ installation.

---

## 5. Clone and local development

Quick path: `npm run setup` (or `npm run setup:dev`) as described in section 3.
The manual equivalent is:

```bash
git clone https://github.com/sanjayksanthosh/eduflow-lms.git
cd eduflow-lms
npm install                          # also runs prisma generate
cp .env.example backend/.env          # fill real local values
npm run db:push                       # needs MongoDB replica set
npm run db:seed                       # demo data
npm run dev                           # API :5000, React :5173
```

React: `http://localhost:5173` · Swagger: `http://localhost:5000/api/docs`.

Flutter:

```bash
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port=19010 \
  --dart-define=EDUFLOW_API_URL=http://localhost:5000/api
```

For Android emulator/iOS simulator, use
`--dart-define=EDUFLOW_API_URL=http://10.0.2.2:5000/api`. For a physical device,
use the LAN IP, e.g. `http://192.168.1.4:5000/api`.

Release builds hide the dev-only demo account chips and server URL editor.

---

## 6. Production deploy from any PC

Vercel does **not** install Flutter. The production Flutter bundle is committed
at `mobile/build/web-prod`, built with:

```bash
cd mobile
flutter build web --release --no-wasm-dry-run \
  --base-href=/mobile/ \
  --dart-define=EDUFLOW_API_URL=https://eduflow-lms-gamma-two.vercel.app/api \
  --output=build/web-prod
cd ..
```

Then, from the repo root:

```bash
npm run build:frontend          # optional locally; Vercel runs full build
node scripts/prepare-vercel-public.mjs
npx vercel --prod --yes
```

`npm run build:vercel` on Vercel runs `npm run build` plus
`node scripts/prepare-vercel-public.mjs`. The prepare script copies React to
`/` and Flutter to `/mobile/` inside `public/`.

Important deployment detail:

- `.vercelignore` contains **`/public`**, not `public`. It must stay anchored.
  An unanchored `public` also excluded `frontend/public/`, which broke
  `mobile-sw-guard.js`, favicons, and brand images in production.
- `frontend/public/mobile-sw-guard.js` clears stale service workers that cached
  the React shell at `/mobile/`.
- `mobile/build/web-prod` is committed intentionally; Git integration is off,
  but keeping it in Git makes a future Git-based deploy safe.

Verify after deploy:

```bash
curl https://eduflow-lms-gamma-two.vercel.app/api/health
curl -I https://eduflow-lms-gamma-two.vercel.app/
curl -I https://eduflow-lms-gamma-two.vercel.app/mobile/
```

Expected: health `200` with `"database":"up"`, React `200 text/html`, Flutter
`200 text/html`, no console errors.

---

## 7. Architecture and product decisions

- One Vercel project serves React, Flutter web, and Express on one origin.
- Flutter web uses `<base href="/mobile/">`, so the API URL must be absolute:
  `https://eduflow-lms-gamma-two.vercel.app/api`. A root-relative `/api` would
  hit `/mobile/api`.
- The shell uses role-based destinations from `GET /api/auth/me`.
- Batch detail, admin batch detail, course detail, assignment detail, and
  mentor student detail are pushed full-screen routes, not dialogs.
- Admin has no standalone Courses tab in the global navigation; Courses lives
  in the batches workspace (`admin_batches_screen.dart`).
- Student notifications are global in the shell, but API-backed notification
  routes are student-only:
  - `GET /api/student/notifications`
  - `POST /api/student/notifications/:id/read`
  - `POST /api/student/notifications/read-all`
- Students cannot mark lessons complete. Mentors mark completion for students
  in their batches via `POST /api/mentor/batches/:batchId/lessons/...`.
- Mentor assignment creation uses `POST /api/mentor/assignments`. Admin
  assignment creation is broken server-side because Zod strips the required
  `mentorId`; do not use that path.
- Each batch shows student count. Home screens show today/next class.
- Class schedule date math uses `EDUFLOW_TIMEZONE` (`Asia/Kolkata` by default)
  because Vercel runs in UTC and the institute timetable is local.
- Access tokens are refreshed proactively before the first `/auth/me` call on a
  restored session, so a cold start does not emit a visible 401.

Key files:

| File | Purpose |
| --- | --- |
| `backend/src/utils/schedule.ts` | Timezone-aware today/next class logic |
| `backend/src/controllers/mentor.controller.ts` | Batch detail includes mentor |
| `mobile/lib/core/api_client.dart` | Auth, refresh, absolute API URL |
| `mobile/lib/core/session.dart` | Restore/login/sign-out |
| `mobile/lib/core/feedback.dart` | Toasts/snackbars |
| `mobile/lib/core/motion.dart`, `navigation.dart` | Animations and routes |
| `mobile/lib/screens/shell.dart` | Role navigation and notifications |
| `mobile/lib/screens/shared/batch_detail_screen.dart` | Batch detail |
| `mobile/lib/screens/mentor/assignment_editor_screen.dart` | Mentor assignment creation |
| `mobile/lib/screens/mentor/mentor_student_detail_screen.dart` | Lazy student tabs |
| `mobile/lib/screens/student/student_course_detail_screen.dart` | Read-only lessons |
| `scripts/prepare-vercel-public.mjs` | Build output assembly |
| `vercel.json`, `src/index.ts`, `.vercelignore` | Vercel routing/bundling |

---

## 8. Verified role flows

### Admin

- Dashboard: Active students `2`, Mentors `2`, Active batches `2`, Courses `1`.
- Students tab: search, add student, student detail sheet with progress,
  attendance, marks, submissions, suspend/reset password.
- Mentors tab: mentor list and batch counts.
- Batches workspace: list, new batch, batch detail, assign/remove students,
  edit batch (name, code, course, mentor, start/end date, class days/time,
  capacity, status, description), courses sub-tab.
- Profile: account details, change password, sign out.
- Destructive delete actions were intentionally not exercised during QA.

### Mentor

- Overview: batch/student/attendance/pending counts, today + next class,
  announcements.
- Batches: batch rows open pushed detail with mentor name and student count.
- Students: compact list, summary sheet, lazy full detail with Overview,
  Profile, Attendance, and Lessons tabs. Lessons checkboxes mark completion.
- Attendance: batch/date sheet, mark all present, save.
- Tasks: assignments/announcements tabs, FAB with accessible tooltip
  (`New assignment` / `New announcement`), assignment editor creates through
  mentor endpoint, assignment detail, grading dialog updates status.
- Batch/assignment/student routes do not fall into the wrong role section.

### Student

- Home: stats, today/next class, courses, upcoming assignments, latest marks,
  notices.
- Notifications: global button, list, open, mark all read.
- Courses: compact list with view-all, read-only course detail with real counts
  (`67% complete · 2/3 lessons`). No lesson completion control.
- Tasks: assignments, details, submission-only flow.
- Attendance: rate, present/late/absent counts, history with View more.
- Profile: account details, password/server tools in dev builds, sign out.

### Session/console

- Restored session: `/api/auth/refresh` then `/api/auth/me`, no 401.
- Final production check: no browser console errors on `/` or `/mobile/`.
- Final network check: no unexpected 401/5xx on verified flows.

---

## 9. Flutter web / iOS notes

- Flutter web production bundle: `mobile/build/web-prod`.
- Dev build output: `mobile/build/web` (ignored by Git).
- Release builds hide demo chips and the server URL editor.
- iOS/TestFlight is paused because it requires an active Apple Developer
  Program membership ($99/year).
- Codemagic config: [`codemagic.yaml`](codemagic.yaml).
- Guide: [`IOS_CODEMAGIC.md`](IOS_CODEMAGIC.md).
- Bundle ID: `com.sanjayksanthosh.eduflow`.
- Codemagic secret group: `eduflow_appstore`.
- Required Codemagic secrets: `APP_STORE_CONNECT_PRIVATE_KEY`,
  `APP_STORE_CONNECT_KEY_IDENTIFIER`, `APP_STORE_CONNECT_ISSUER_ID`,
  `CERTIFICATE_PRIVATE_KEY`.
- `ios_distribution_private_key.pem` and `*.p8` are gitignored and must be
  provided securely on the build machine. Do not commit or share them.
- `codemagic.yaml` builds with
  `EDUFLOW_API_URL=https://eduflow-lms-gamma-two.vercel.app/api`.

---

## 10. Final validated state before handoff

- `dart format lib` — clean.
- `flutter analyze` — `No issues found!`.
- Production Flutter build — succeeded.
- `npm run build:backend` — succeeded.
- Vercel production deploy — succeeded; alias pointed to
  `eduflow-ppjcrowhz-sanjayksanthoshs-projects.vercel.app`.
- `/`, `/mobile/`, `/api/health` — all `200`.
- React assets including `/mobile-sw-guard.js`, favicons, brand images — `200`
  with correct MIME types.
- Browser console — clean on both surfaces.
- All changes were committed and pushed from `main` to
  `origin/main` as part of this handoff.
