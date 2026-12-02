# 777 UGI deployment

## Structure

- `777seller/backend` — single Node/Express API and Socket.IO server
- `777seller` — Seller Flutter app/web
- `777partner` — Partner Flutter app/web
- `777Admin` — React/Vite admin panel
- `777landingpage` — static onboarding site

## Database setup

1. Create a Supabase project.
2. Run `777seller/backend/supabase_schema.sql` in Supabase SQL Editor.
3. Keep the backend database private; do not put service keys in Flutter or React.
4. Rotate any credentials previously stored in local files/source control.

Required backend environment:

```env
PORT=5001
DATABASE_URL=postgresql://...
SUPABASE_URL=https://<project>.supabase.co
SUPABASE_SERVICE_ROLE_KEY=<server-only-key>
JWT_SECRET=<32+ random characters>
ADMIN_EMAIL=admin@example.com
ADMIN_PASSWORD=<12+ characters>
NODE_ENV=development
DEV_OTP=<only for local testing>
```

`DEV_OTP` is local-only. Production OTP needs a real SMS provider implementation.

## Hosting

1. Deploy `777seller/backend` to Render, Railway, Fly.io, or a VPS.
2. Set the environment variables above in the host dashboard.
3. Start command: `npm start`; health check: `/api/health`.
4. Build/deploy `777Admin` as a static Vite site and set `VITE_API_BASE_URL` to the HTTPS backend URL.
5. Build Flutter apps with the same backend URL:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://api.example.com
```

6. Host `777landingpage` as a static site. Point signup/API requests to the backend URL.

Do not rely on automatic SSH/localtunnel for production. Use a stable HTTPS domain and restrict CORS to the deployed app domains.

## Local run

```bash
npm --prefix 777seller/backend install
npm --prefix 777seller/backend start
npm --prefix 777Admin install && npm --prefix 777Admin run dev
```
