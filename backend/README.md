# BingeVault API

Node.js + Express REST API used by the BingeVault Flutter app. Data is stored in SQLite
(`node:sqlite`, built into Node 22), so there are no native dependencies to compile.

## Run locally

```bash
cd backend
npm install
npm run seed     # optional: demo@bingevault.app / demo12345
npm start        # http://localhost:4000
npm test         # 13 automated API tests
```

Environment variables: `PORT` (4000), `DB_FILE` (`data/bingevault.db`), `JWT_SECRET`,
`JWT_EXPIRES_IN` (`30d`).

## Endpoints

All routes except `/api/health`, `/register` and `/login` need `Authorization: Bearer <token>`.

| Method | Path | Purpose |
|--------|------|---------|
| GET | `/api/health` | Liveness check used by the app's connectivity monitor |
| POST | `/api/auth/register` | Create account → `{ token, user }` |
| POST | `/api/auth/login` | Sign in → `{ token, user }` |
| GET / PUT / DELETE | `/api/auth/me` | Read, update (name, daily goal) or delete the account |
| GET | `/api/titles?status=&q=` | List vault titles |
| GET | `/api/titles/:id` | Read one title |
| POST | `/api/titles` | Create (client-generated UUID, idempotent) |
| PUT | `/api/titles/:id` | Update; send `version` for optimistic concurrency, `?force=true` to overwrite |
| DELETE | `/api/titles/:id` | Soft delete |
| GET/POST/PUT/DELETE | `/api/sessions[/:id]` | Watch-log entries (`?title_id=` filter) |
| GET/POST/PUT/DELETE | `/api/plans[/:id]` | Binge plans |
| GET | `/api/sync/changes?since=` | Everything changed since a timestamp, incl. deletions |

Errors always use one envelope:

```json
{ "error": { "code": "VALIDATION_ERROR", "message": "Validation failed", "details": { "name": "name is required" } } }
```

| Status | When |
|--------|------|
| 400 | Validation error, malformed JSON, bad id |
| 401 | Missing/expired token, wrong credentials |
| 404 | Record not found (or belongs to another user) |
| 409 | Email taken, or `version` is stale (body contains the server copy) |
| 500 | Unexpected server error |

## Deploy

* **Render**: the repository root contains `render.yaml` (New → Blueprint).
* **Docker**: `docker build -t bingevault-api backend && docker run -p 4000:4000 -v bv:/data bingevault-api`.
