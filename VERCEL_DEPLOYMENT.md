# Vercel deployment

This repo is configured as **one Vercel project** that hosts all three surfaces
on one domain:

| Path | App |
| --- | --- |
| `/` | React web dashboard |
| `/mobile/` | Flutter web app (all three roles) |
| `/api/*` | Express REST API + Swagger at `/api/docs` |

Using one domain keeps every request same-origin, so the React app and the
production Flutter build call `/api` without CORS or hardcoded backend hosts.

## What is already configured

- `vercel.json` selects the Express framework preset, installs the npm workspace
  root, builds the backend and React, copies the built React assets into
  `public/`, and exposes the compiled Express app from `src/index.ts`.
- `src/index.ts` is the Vercel Express entrypoint. It imports `backend/dist/app.js`
  so the whole backend is included in the function bundle. Local development
  still uses `backend/src/index.ts`.
- `scripts/prepare-vercel-public.mjs` copies `frontend/dist` to `/` and
  `mobile/build/web-prod` to `/mobile/`.
- `mobile/build/web-prod` is prebuilt with `--base-href=/mobile/` and an absolute
  `EDUFLOW_API_URL=https://eduflow-lms-gamma-two.vercel.app/api`. A root-relative
  `/api` would resolve against the `/mobile/` base tag and hit `/mobile/api`.
  Keep the bundle in Git if you deploy through Git integration.
- The React service worker excludes `/mobile/` from its navigation fallback, and
  `frontend/public/mobile-sw-guard.js` clears older workers that cached the React
  shell there. Both apps can therefore share one Vercel origin.
- `.vercelignore` anchors the generated root output with `/public` (not `public`,
  which would also exclude `frontend/public`). It excludes local-only artifacts
  but keeps `frontend/public` assets and the production Flutter bundle.

## 1. MongoDB Atlas

Prisma's MongoDB connector needs a replica set; Atlas already provides one.

1. Create an M0+ cluster and a database user.
2. Allow network access from `0.0.0.0/0` (Vercel egress addresses are dynamic).
3. Copy the SRV connection string, for example:
   `mongodb+srv://USER:PASSWORD@CLUSTER.mongodb.net/eduflow?retryWrites=true&w=majority`.

## 2. Vercel environment variables

Create a Vercel project from this repository (root directory = repo root), then
add the variables from `vercel.env.example`. A local development template is
also available at `.env.example`. The minimum set is:

- `DATABASE_URL`
- `JWT_ACCESS_SECRET`
- `JWT_REFRESH_SECRET`
- `CORS_ORIGINS` = the deployed URL (and any custom domain)
- `CLIENT_URL` = the deployed URL
- `API_URL` = `https://<deployed-url>/api`

Add Cloudinary/SMTP variables only if you need persisted uploads or email.
Local `uploads/` is not persistent on Vercel.

## 3. Initialize the database once

Run this locally with the same Atlas connection string that Vercel uses:

```bash
DATABASE_URL="mongodb+srv://..." npm run db:push
DATABASE_URL="mongodb+srv://..." npm run db:seed
```

The seed creates the demo admin, mentor, student, course, batch and settings.

## 4. Deploy

### Option A — Vercel CLI (deploys the current working tree, including uncommitted changes)

```bash
npm i -g vercel@latest
vercel link --yes --token "$VERCEL_TOKEN"

# Add env vars once (example):
printf '%s' "$DATABASE_URL" | vercel env add DATABASE_URL production --token "$VERCEL_TOKEN"

vercel deploy --prod --yes --token "$VERCEL_TOKEN"
```

### Option B — Git integration

Commit and push the changes, including `mobile/build/web-prod`, then Vercel
deploys automatically.

## 5. Verify after deploy

```bash
curl https://<deployed-url>/api/health
curl https://<deployed-url>/api/docs
```

Open `https://<deployed-url>/` for React and `https://<deployed-url>/mobile/`
for Flutter web. Sign in with:

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@eduflow.app` | `Admin@123` |
| Mentor | `mentor.john@eduflow.app` | `Mentor@123` |
| Student | `student.alice@eduflow.app` | `Student@123` |

## Flutter bundle updates

The Vercel build does not install Flutter. After changing Flutter code, rebuild
the production bundle locally before deploying:

```bash
cd mobile
flutter build web --release --no-wasm-dry-run \
  --base-href=/mobile/ \
  --dart-define=EDUFLOW_API_URL=https://eduflow-lms-gamma-two.vercel.app/api \
  --output=build/web-prod
```

Then redeploy. The local development build remains at `mobile/build/web`; it is
gitignored and normally targets your LAN API URL, e.g.
`http://192.168.1.4:5000/api`.
