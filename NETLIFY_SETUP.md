# Netlify Deployment Guide & Shared Database Architecture

This repository contains 4 distinct client applications (frontends) that connect to a **single shared database** (Supabase) via a central Node.js API backend:

1. **`777 Admin `** (React + Vite Web App)
2. **`777 Landing Page`** (Static HTML / CSS / JS Seller Onboarding)
3. **`777 Partner `** (Flutter Web Partner / Agent Portal)
4. **`777 Seller App`** (Flutter Web Seller Gateway & Node.js API Backend)

---

## 1. How the Shared Database Works

All 4 frontends share the **exact same database**:
- The **Supabase database** holds all tables (`users`, `transactions`, `settings`, `withdrawals`).
- The **Node.js backend** (`777 Seller App/backend/`) connects directly to Supabase using `SUPABASE_URL` and `SUPABASE_KEY` (or `DATABASE_URL`).
- All 4 frontends send HTTP / WebSocket requests to the **same backend URL** (`API_BASE_URL`).
- Therefore, any transaction made on the Seller App is immediately visible to the Partner and Admin in real time!

```mermaid
graph TD
    Admin["777 Admin (Netlify)"] -->|API_BASE_URL| Backend["Node.js API Server / API host"]
    Landing["777 Landing Page (Netlify)"] -->|API_BASE_URL| Backend
    Partner["777 Partner (Netlify)"] -->|API_BASE_URL| Backend
    Seller["777 Seller App (Netlify)"] -->|API_BASE_URL| Backend
    Backend -->|SUPABASE_URL + KEY| Supabase[("Supabase Cloud DB")]
```

---

## 2. Security: Keeping `.env` Safe from Git

- `.env` files are strictly excluded via root and nested `.gitignore` files (`**/.env*`).
- **Never commit `.env` or credentials to Git.**
- When hosting on Netlify, you do **not** upload `.env` files. Instead, you add the required environment variables in the **Netlify Web Dashboard** (under *Site configuration > Environment variables*).

---

## 3. Netlify 4-Project Setup (Step-by-Step)

In Netlify, click **"Add new site" > "Import an existing project"**, select this Git repository, and configure each site as follows:

### Site 1: 777 Admin Panel
- **Base directory:** `777 Admin ` *(Note: includes trailing space)*
- **Build command:** `npm run build`
- **Publish directory:** `dist`
- **Environment Variables:**
  - `VITE_API_BASE_URL`: `https://<YOUR-BACKEND-DOMAIN>` (e.g. `https://api.yourdomain.com`)

### Site 2: 777 Landing Page
- **Base directory:** `777 Landing Page`
- **Build command:** *(leave empty)*
- **Publish directory:** `.`

### Site 3: 777 Partner App
- **Base directory:** `777 Partner ` *(Note: includes trailing space)*
- **Build command:** `flutter pub get && flutter build web --dart-define=API_BASE_URL=$API_BASE_URL --dart-define=APP_ENV=$APP_ENV`
- **Publish directory:** `build/web`
- **Environment Variables:**
  - `API_BASE_URL`: `https://<YOUR-BACKEND-DOMAIN>/api`
  - `APP_ENV`: `production`

### Site 4: 777 Seller Web App
- **Base directory:** `777 Seller App`
- **Build command:** `flutter pub get && flutter build web --dart-define=API_BASE_URL=$API_BASE_URL --dart-define=APP_ENV=$APP_ENV`
- **Publish directory:** `build/web`
- **Environment Variables:**
  - `API_BASE_URL`: `https://<YOUR-BACKEND-DOMAIN>/api`
  - `APP_ENV`: `production`

---

## 4. Hosting the Shared Node.js Backend

Netlify hosts the static frontends. If you run a Node.js API, it can live on a Netlify Function or a standard Node host; the key point is that the admin portal should use the shared API URL instead of any provider-specific backend endpoint.

### Environment variables to set on your Backend Host:
```env
PORT=5001
JWT_SECRET=8e2c8a2b53d472a1e64903df1972b9a7c3e5d081b7e12e3e5cf701ab0ba0d473
SUPABASE_URL=https://<your-project-ref>.supabase.co
SUPABASE_KEY=<your-supabase-service-or-anon-key>
DATABASE_URL="postgresql://postgres:PASSWORD@db.<your-project-ref>.supabase.co:5432/postgres"
```

Once the backend is online, copy its public URL into `API_BASE_URL` on all 4 Netlify frontends.
