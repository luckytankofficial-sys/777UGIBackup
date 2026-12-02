# 777 Gateway - Master Admin Portal

The official Master Super Admin Dashboard for the 777 USDT Settlement & Hawala OTC Gateway platform.

---

## 🚀 Features

- **Dashboard & Analytics**: Real-time stats on settlements, volume, active sellers, and revenue.
- **USDT Deposits & Approvals**: Live transaction approval, TX hash verification, and screenshot review.
- **Partner & Agent Management**: Manage OTC agents, referral codes, custom commission cuts, and debording.
- **Merchant Seller Oversight**: Monitor KYC status, bank details, and merchant transaction records.
- **Rates & Wallets Configuration**: Set TRC20, ERC20, and BEP20 deposit addresses and USD/INR exchange rates.
- **Direct Payout Dispatch**: Settle fiat payouts to merchant bank accounts / UPI.

---

## 🛠️ Getting Started

### 1. Prerequisites
- Node.js (v18 or higher)
- NPM or PNPM

### 2. Installation
```bash
npm install
```

### 3. Environment Setup
Copy `.env.example` to `.env`:
```bash
cp .env.example .env
```
Set your backend API URL in `.env`:
```env
VITE_API_BASE_URL=http://127.0.0.1:5001
```

### 4. Running Locally
```bash
npm run dev
```
Open [http://localhost:5174](http://localhost:5174) in your browser.

### 5. Production Build
```bash
npm run build
```
The compiled static assets will be in the `dist/` directory.

---

## 🌐 Deployment

### Deploy to Vercel (Recommended)
1. Import this repository into Vercel.
2. Set Framework Preset: `Vite`.
3. Set Build Command: `npm run build`.
4. Set Output Directory: `dist`.
5. Add Environment Variable:
   - `VITE_API_BASE_URL`: `https://<your-live-backend-url>`
6. Deploy!

### Deploy to Netlify
Pre-configured with `netlify.toml` for automatic SPA redirects:
1. Connect repository to Netlify.
2. Build command: `npm install && npm run build`
3. Publish directory: `dist`
4. Deploy!
