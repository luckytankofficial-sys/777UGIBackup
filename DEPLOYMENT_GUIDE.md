# 777 Platform - Production Deployment Guide

Live production deployment details and configuration for the entire 777 platform.

---

## 📋 Live Deployments Overview

| Component | Platform | Repository / URL | Status |
|---|---|---|---|
| **Backend API** | Vercel Serverless | [https://backend777.vercel.app](https://backend777.vercel.app) | 🟢 Live & Healthy |
| **Seller Registration Page** | Vercel CDN | [https://sellerregistration777.vercel.app](https://sellerregistration777.vercel.app) | 🟢 Live (Official 777 Logo + Direct 26MB APK) |
| **Admin Panel** | Vercel | `https://github.com/777UGI/777adminportal.git` | 🟡 Ready to Deploy |
| **Database** | Supabase PostgreSQL | Tokyo Pooler (`aws-0-ap-northeast-1.pooler.supabase.com`) | 🟢 Connected |

---

## 🔑 Super Admin Credentials
- **Username**: `RockyMerchant`
- **Password**: `Lt@12345`

---

## 📱 1. Seller Registration & APK Download
- **Live URL**: `https://sellerregistration777.vercel.app/`
- **Direct APK Link**: `https://sellerregistration777.vercel.app/download/seller-app.apk`
- **Branding**: Official metallic silver **777 Logo** (`/assets/777logo.png`) with green arrow & candlestick chart.
- **APK Details**: Split release APK (`arm64-v8a`), size **26 MB** (well below Vercel's 50MB limit).

---

## ⚙️ 2. Deploy Admin Portal (`777Admin`) on Vercel

1. Open [Vercel Dashboard](https://vercel.com/dashboard) and click **Add New...** -> **Project**.
2. Import repository: `https://github.com/777UGI/777adminportal.git`
3. Configure settings:
   - **Framework Preset**: `Vite`
   - **Root Directory**: `./` (leave default)
   - **Build Command**: `npm run build`
   - **Output Directory**: `dist`
4. In **Environment Variables**, add:
   ```env
   VITE_API_BASE_URL=https://backend777.vercel.app
   ```
5. Click **Deploy**.
6. Once deployed, log in using `RockyMerchant` / `Lt@12345`.

---

## 🎯 Verification Checklist

- [x] Backend live on Vercel: `https://backend777.vercel.app/api/health` returns `200 OK`
- [x] Backend connects to Supabase via Tokyo IPv4 pooler
- [x] Seller onboarding page live: `https://sellerregistration777.vercel.app/`
- [x] Official metallic 777 logo loads on form, success panel, and favicon
- [x] APK direct download works on mobile devices (26 MB `777_Seller_App.apk`)
- [ ] Admin Portal deployed on Vercel with `VITE_API_BASE_URL=https://backend777.vercel.app`

