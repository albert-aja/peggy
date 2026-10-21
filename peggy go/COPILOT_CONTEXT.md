# Peggy Project — Copilot Session Context (2026-05-01)

## Project Structure
- `backend/` — Go 1.23, Gin, GORM + Postgres (Supabase)
- `frontend/` — React 18 + Vite 5, Zustand, TailwindCSS
- `mobile/` — Flutter + supabase_flutter

## Backend Stack
- Entry: `backend/cmd/server/main.go` — loads `.env` via `godotenv.Overload()`, inits DB, starts Gin on `:8080`
- Packages: `internal/db`, `internal/models`, `internal/middleware`, `internal/handlers`
- DB: Supabase Postgres via `DATABASE_URL` env var (pooler URL format required)
- Auth: `internal/middleware/auth.go` — JWT HS256 via `SUPABASE_JWT_SECRET`; `DISABLE_AUTH=true` bypasses for dev
- CRUD: `internal/handlers/categories.go` — full CRUD on `/api/categories`
- `go.work` at repo root: `use (./backend)`

## backend/.env (gitignored — fill these in)
```
DATABASE_URL=postgresql://postgres.bhdefishdgnflmumrbzr:[password]@aws-1-ap-southeast-1.pooler.supabase.com:5432/postgres
SUPABASE_JWT_SECRET=        ← from Supabase Dashboard → Settings → API → JWT secret
DISABLE_AUTH=true
DEV_USER_ID=                ← real UUID from Supabase auth.users — needed for POST with DISABLE_AUTH=true
PORT=8080
```
- MUST use Session Pooler URL (aws-1-ap-southeast-1), NOT direct host (db.*.supabase.co)
- Table is managed by Supabase migrations — no AutoMigrate in code

## Category Table Schema (Supabase)
```sql
id          UUID PRIMARY KEY DEFAULT uuid_generate_v4()
user_id     UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE
name        TEXT NOT NULL
parent_id   UUID REFERENCES categories(id) ON DELETE CASCADE
type        TEXT CHECK (type IN ('income','expense')) NOT NULL
icon        TEXT
color       TEXT
is_system   BOOLEAN DEFAULT FALSE
sort_order  INT DEFAULT 0
created_at  TIMESTAMP DEFAULT NOW()
updated_at  TIMESTAMP DEFAULT NOW()
deleted_at  TIMESTAMP
```

## Frontend
- Vite dev on `:5173`, proxy `/api` → `http://localhost:8080` (in `vite.config.js`)
- `frontend/.env.local` — fill in:
  ```
  VITE_API_BASE_URL=
  VITE_SUPABASE_URL=https://bhdefishdgnflmumrbzr.supabase.co
  VITE_SUPABASE_ANON_KEY=   ← from Supabase Dashboard → Settings → API
  ```
- `src/lib/supabaseClient.js` — Supabase JS client
- `src/stores/authStore.js` — Zustand auth; syncs JWT to localStorage as `supabase_access_token`
- `src/pages/Login.jsx` — email/password login
- `src/pages/Categories.jsx` — full CRUD for categories
- `src/stores/categoryStore.js` — calls `/api/categories`, reads token from localStorage

## Mobile
- Flutter + `supabase_flutter` + `flutter_dotenv`
- `mobile/.env` (gitignored) — `SUPABASE_URL` and `SUPABASE_ANON_KEY`
- Firebase fully removed

## How to Run (dev)
```bash
# Backend
cd backend
go run ./cmd/server

# Frontend
cd frontend
npm run dev
```

## Key Gotchas
- `godotenv.Overload()` is intentional — overrides shell env vars so `.env` always wins
- Supabase direct host (`db.*.supabase.co`) is often DNS-blocked; always use pooler
- `DEV_USER_ID` must be a real UUID from `auth.users` — categories table has FK constraint
- Never pin indirect Go module versions manually — let `go mod tidy` resolve them

## Pending Next Steps
- [ ] Fill in `DEV_USER_ID` in `backend/.env`
- [ ] Fill in `VITE_SUPABASE_URL` + `VITE_SUPABASE_ANON_KEY` in `frontend/.env.local`
- [ ] Fill in `SUPABASE_JWT_SECRET` in `backend/.env` for production
- [ ] Verify end-to-end CRUD flow with real Supabase connection
- [ ] Dockerize backend + frontend for WSL Ubuntu
