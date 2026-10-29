# 777 Gateway - Core API & Database Backend

The central REST and WebSocket API service for the 777 USDT Gateway platform, powering the Master Admin Panel, Seller Mobile App, Partner Agent App, and Customer Onboarding Portal.

---

## 🚀 Technology Stack

- **Runtime**: Node.js (v18+)
- **Framework**: Express.js
- **Database**: Supabase PostgreSQL (`pg` pool connection)
- **Authentication**: JWT & Bcrypt (Password-based auth, zero OTP reliance)
- **Realtime**: Socket.IO & WebSocket event dispatching
- **Payment & Channels**: USDT (TRC20, ERC20, SOL) & Fiat Bank/UPI settlement logic

---

## 🛠️ Getting Started

### 1. Installation
```bash
npm install
```

### 2. Environment Setup
Create a `.env` file from `.env.example`:
```bash
cp .env.example .env
```
Ensure your database URL and admin credentials are set:
```env
PORT=5001
NODE_ENV=production
JWT_SECRET=777-ugi-secret-key-2025-secure-auth-token-prod
DATABASE_URL=postgresql://postgres:luckytankisagoodboy@db.rydsvokxdrgudafwjdap.supabase.co:5432/postgres
ADMIN_USERNAME=RockyMerchant
ADMIN_PASSWORD=Lt@12345
```

### 3. Run Locally
```bash
npm start
```
Server listens on [http://localhost:5001](http://localhost:5001).

---

## 🌐 Cloud Deployment (Render / Railway)

### Deploying to Render.com
1. Create a **New Web Service** connected to this repository.
2. Root Directory: `.`
3. Build Command: `npm install`
4. Start Command: `npm start`
5. Add the Environment Variables from `.env.example`.
6. Click **Deploy**.
