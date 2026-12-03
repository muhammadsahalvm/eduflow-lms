# EduFlow Frontend

React 19 + Vite + TypeScript dashboard for EduFlow LMS.

## Run standalone (uses the live Vercel backend)

This frontend is preconfigured to call the deployed backend at
`https://eduflow-lms-gamma-two.vercel.app/api`, so you can clone just the
`frontend/` folder onto another PC and run it without a local backend.

```bash
cd frontend
npm install
npm run dev
```

Open http://localhost:5173.

Demo logins:

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@eduflow.app` | `Admin@123` |
| Mentor | `mentor.john@eduflow.app` | `Mentor@123` |
| Student | `student.alice@eduflow.app` | `Student@123` |

## Use a local backend instead

Edit `frontend/.env` (or `.env.local`) and set:

```env
VITE_API_URL=http://localhost:5000/api
```

Then start the backend from the repo root and restart the Vite dev server.

## Build

```bash
npm run build
npm run preview
```

## Notes

- `VITE_API_URL` is a public client-side value (no secrets).
- If the deployed Vercel backend blocks your origin with CORS, add your dev
  origin (e.g. `http://localhost:5173`) to the backend `CORS_ORIGINS` env var.
