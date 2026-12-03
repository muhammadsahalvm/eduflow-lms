# EduFlow LMS



A modern Learning Management System with role-based dashboards for **Admin**,
**Mentor**, and **Student**.

> **New machine or new OpenCode session?** Start with
> [`HANDOFF.md`](HANDOFF.md). It contains the live URLs, demo logins, deploy
> commands, verified role flows, and all non-secret operational details.


- **Backend**: Node.js, Express 4, TypeScript, Prisma ORM + MongoDB, JWT auth

- **Frontend**: React 19, Vite, TypeScript, Tailwind CSS 4, Base UI

- **API docs**: Swagger UI at `/api/docs`



## Screenshots



| Sign in | Admin dashboard |

| --- | --- |

| ![Sign in](docs/screenshots/login-desktop.png) | ![Admin dashboard](design/admin_dashboard_overview_analytics/screen.png) |



| Mentor schedule & grading | Student courses |

| --- | --- |

| ![Mentor hub](design/mentor_hub_schedule_attendance_grading/screen.png) | ![Student portal](design/student_portal_courses_progress/screen.png) |



The sign-in screen is a screenshot of the running app; the dashboard images are the

design previews in `design/` that the role dashboards are built from. Mobile layouts

live in the same folders (`*_mobile`).



## Project structure



```

backend/   Express API (src), Prisma schema + seed
frontend/  React SPA (src)
mobile/    Flutter app for Android, iOS and web (one codebase, all 3 roles)
src/       Vercel Express entrypoint
scripts/   Vercel static-asset preparation
vercel.json  Vercel config (React + Flutter web + API on one domain)
render.yaml  Render blueprint (alternative production deploy)
```



## Frontend only (uses live Vercel backend)

If you only need the React frontend on another PC, clone/copy the `frontend/`
folder and run it by itself. It is preconfigured to use the deployed Vercel
backend:

```bash
cd frontend
npm install
npm run dev
```

Open http://localhost:5173. The frontend reads `VITE_API_URL` from
`frontend/.env` (defaults to
`https://eduflow-lms-gamma-two.vercel.app/api`). To point at a local backend,
change it to `http://localhost:5000/api` and restart Vite.

## Local development (full stack)

Prerequisites: Node.js >= 20, npm 10+, and a running MongoDB replica set
(`rs0`) on `127.0.0.1:27017` (the Prisma MongoDB connector requires a replica
set). If you do not have MongoDB, install Docker Desktop — the setup script
starts a local replica set for you with `docker compose`.

### One command for a fresh PC

```bash
git clone https://github.com/sanjayksanthosh/eduflow-lms.git
cd eduflow-lms
npm run setup:dev
```

`npm run setup:dev` installs the workspaces, creates `backend/.env` with
generated JWT secrets, starts a local MongoDB replica set when the configured
database is unreachable, syncs the Prisma schema, seeds the demo accounts, and
launches the API + web app. Open http://localhost:5173.

Use `npm run setup` if you only want the install and seed steps without
starting the servers. Both commands are idempotent and accept `--skip-install`,
`--skip-seed`, `--install` (force reinstall) and `--dev`.

### Manual steps

```bash
npm install                    # installs workspaces, runs prisma generate
cp .env.example backend/.env   # adjust DATABASE_URL / secrets as needed
npm run db:push                # create collections from the Prisma schema
npm run db:seed                # optional: demo data
npm run dev                    # backend :5000, frontend :5173
```

Open http://localhost:5173. Swagger docs: http://localhost:5000/api/docs.
For full-stack local dev, set `frontend/.env` to
`VITE_API_URL=http://localhost:5000/api` so the web app uses the local API.



Demo accounts (seeded):



| Role    | Email                     | Password   |

| ------- | ------------------------- | ---------- |

| Admin   | admin@eduflow.app         | Admin@123  |

| Mentor  | mentor.john@eduflow.app   | Mentor@123 |

| Student | student.alice@eduflow.app | Student@123 |



### Scripts



| Command           | Description                        |
| ----------------- | ---------------------------------- |
| `npm run setup`   | One-command install, env setup, schema sync and seed |
| `npm run setup:dev` | Same as `setup`, then start both servers |
| `npm run dev`     | Backend + frontend concurrently    |

| `npm run build`   | Build backend (`tsc`) + frontend   |

| `npm run start`   | Run the compiled backend           |

| `npm run lint`    | Lint backend, typecheck frontend   |

| `npm run test`    | Backend unit tests (Vitest)        |

| `npm run db:push` | Sync the Prisma schema to Mongo    |

| `npm run db:seed` | Load admin, demo role users and settings |



### Tests



```bash

npm run test        # 26 tests across 5 files

```



The suite covers the parts that do not need a database:

| File | Covers |
| --- | --- |
| `backend/src/utils/pagination.test.ts` | page/limit clamping, skip maths, search filters, date parsing, day boundaries |
| `backend/src/utils/ApiError.test.ts` | status helpers, operational flag, validation details |
| `backend/src/utils/ApiResponse.test.ts` | response envelope and pagination metadata |
| `backend/src/utils/password.test.ts` | bcrypt hashing and verification |
| `backend/src/services/query-shape.test.ts` | relation-safe student/mentor search and unassigned-student dashboard queries |

## Flutter app (all three roles)

`mobile/` is a single Flutter app used by admins, mentors and students. The
bottom navigation is built from the signed-in user's role (`ADMIN`, `MENTOR`,
`STUDENT`), resolved from `GET /api/auth/me`.

Prerequisites: Flutter SDK 3.x with Dart 3.10+ (the web build needs a Chrome
device). The app talks to the same Express API as the web dashboard.

```bash
cd mobile
flutter pub get
flutter test
flutter analyze

# Web (port 19010 is already allowed by backend CORS_ORIGINS)
flutter run -d chrome --web-port=19010 \
  --dart-define=EDUFLOW_API_URL=http://localhost:5000/api

# Android emulator / iOS simulator
flutter run --dart-define=EDUFLOW_API_URL=http://10.0.2.2:5000/api
```

The API URL can also be changed at runtime from **Profile -> Server URL** on
the device, which is handy when the backend is not on localhost. Defaults are
`http://localhost:5000/api` on web and `http://10.0.2.2:5000/api` on mobile.

For iOS TestFlight builds via Codemagic, see [`IOS_CODEMAGIC.md`](IOS_CODEMAGIC.md).

### End-to-end workflow

1. **Admin** signs in, opens **Students**, taps **+ Add student**, fills in the
   name, email, temporary password, batch and status. The account is created
   through `POST /api/admin/students` and appears in the directory immediately.
   From a student's detail sheet the admin can change batch/status, reset the
   password, and view attendance, assignments and marks.
2. **Student** signs in with the credentials the admin provided (demo:
   `student.alice@eduflow.app` / `Student@123`). **Home** shows progress, marks,
   attendance, today's/next class and upcoming work; **Courses** opens course
   lessons as read-only because completion is recorded by the mentor; **Tasks**
   shows assignments and submissions; **Attendance** shows the daily record.
   No second app is needed.
3. **Mentor** signs in and sees **Students** (all assigned students with
   attendance %, marks and progress, plus a detail view with per-student
   history), **Attendance** (batch/date sheet that can be saved), and **Tasks**
   (assignments, submissions, grading and announcements). The React dashboard
   exposes the same workflows at http://localhost:5173.

Tokens are persisted with `shared_preferences` so a reload keeps the user
signed in; a 401 triggers a refresh-token retry, then sign-out. For production
use `flutter_secure_storage` (or platform keychain/keystore) instead.

## Production deployment (Vercel + MongoDB Atlas)

See [VERCEL_DEPLOYMENT.md](VERCEL_DEPLOYMENT.md) for the full guide. In short,
`vercel.json` deploys the Express API at `/api`, the React dashboard at `/`, and
the prebuilt Flutter web app at `/mobile/` on one Vercel domain. Add your Atlas
`DATABASE_URL` and JWT secrets in Vercel, run `npm run db:push` and
`npm run db:seed` once against Atlas, then deploy from the repo root.

## Production deployment (Render + MongoDB Atlas, alternative)


### 1. Create the Atlas cluster



1. Sign in at https://www.mongodb.com/atlas and create a free M0 cluster.

2. **Database Access**: add a database user with a strong password.

3. **Network Access**: allow `0.0.0.0/0` (Render egress IPs are dynamic).

4. Copy the connection string, e.g.

   `mongodb+srv://<user>:<password>@<cluster>.mongodb.net/eduflow?retryWrites=true&w=majority`.



### 2. Push this repo to GitHub



```bash

git init && git add -A && git commit -m "chore: initial commit"

git branch -M main

git remote add origin git@github.com:<you>/eduflow-lms.git

git push -u origin main

```



### 3. Deploy via Render blueprint



1. Render dashboard -> **New** -> **Blueprint**, select the repo.

2. `render.yaml` is detected automatically; fill in the required env vars:



   | Var                  | Value                                   |

   | -------------------- | --------------------------------------- |

   | `DATABASE_URL`       | your Atlas connection string            |

   | `JWT_ACCESS_SECRET`  | `openssl rand -hex 48` output           |

   | `JWT_REFRESH_SECRET` | `openssl rand -hex 48` output           |

   | `CORS_ORIGINS`       | `https://<app>.onrender.com`            |

   | `CLIENT_URL`         | `https://<app>.onrender.com`            |

   | `API_URL`            | `https://<app>.onrender.com/api`        |

   | `CLOUDINARY_*`       | optional, for persisted uploads         |

   | `SMTP_*`             | optional, for emails                    |



3. Deploy. On the free plan the first boot can take a minute or two; Render

   waits on the `/api/health` check.

4. After the first deploy, initialize the database once:



   ```bash

   npm run db:push

   npm run db:seed

   ```



   (run from the repo root against `DATABASE_URL`; then Restart the service)



5. Open `https://<app>.onrender.com` and sign in with a seeded account.



### Notes



- The compiled frontend is served by the same service (`backend/src/app.ts`

  mounts `frontend/dist` in production), so no separate static host or CORS

  config is needed.

- Local file uploads are ephemeral on Render (no persistent disk). Configure

  **Cloudinary** env vars to persist uploads.

- Secrets are only readable by Render; they never ship in the repo.


## Production readiness

- CI runs `npm run lint`, `npm test` and `npm run build` on every push and pull
  request (`.github/workflows/ci.yml`).
- The API refuses to start in production if `DATABASE_URL` is missing, either JWT
  secret is shorter than 32 characters, a secret still contains a placeholder, or
  both JWT secrets are identical.
- Health probes:
  - `GET /api/health/live` — process is serving HTTP (no database call).
  - `GET /api/health/ready` — MongoDB is reachable; returns `503` when it is not.
  - `GET /api/health` — backwards-compatible aggregate used by existing monitors.
- Set `API_DOCS_ENABLED=false` to hide Swagger UI in production.
- Set `CORS_ORIGINS` for custom domains. Same-origin requests work without it.
- Configure `CLOUDINARY_*` for durable uploads. On Vercel and Render, local
  uploads are written to ephemeral storage and disappear on redeploy.
- `npm run docker:up` starts a local MongoDB replica set (`rs0`) on
  `127.0.0.1:27017`; `npm run docker:down` stops it.
- Dependabot (`.github/dependabot.yml`) opens grouped weekly npm updates and
  monthly GitHub Actions/Docker updates.
- Point load-balancer health checks at `/api/health/ready` (Render's
  `render.yaml` already does). Use `/api/health/live` only for restart probes.
- Remaining `npm audit` findings are tracked, not ignored:
  - `zod` 3.x has a memory-exhaustion advisory fixed only in Zod 4. The upgrade
    is deferred because `@hookform/resolvers` 3.x on the frontend requires Zod 3;
    the affected validators only accept bounded payloads.
  - `prisma` advisories come from the development-only Prisma CLI/@prisma/config
    chain, which never runs inside the deployed API.
  - `exceljs`/`uuid` are moderate and only used to generate report files.

## Demo video

<video src="https://raw.githubusercontent.com/sanjayksanthosh/eduflow-lms/master/docs/video/eduflow-brag.mp4" poster="https://raw.githubusercontent.com/sanjayksanthosh/eduflow-lms/master/docs/video/eduflow-brag.jpg" controls width="100%"></video>

[Download the MP4](docs/video/eduflow-brag.mp4) · [Poster](docs/video/eduflow-brag.jpg)

## License

MIT — see [LICENSE](LICENSE).

