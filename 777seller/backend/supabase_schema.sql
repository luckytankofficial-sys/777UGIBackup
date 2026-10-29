-- ========================================================
-- 777 USDT Gateway - Supabase Database Schema
-- Run this in your Supabase Dashboard -> SQL Editor -> Run
-- ========================================================

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. USERS TABLE (Sellers, Partners/Agents, Admins)
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    email TEXT UNIQUE NOT NULL,
    phone TEXT DEFAULT '',
    password TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'seller' CHECK (role IN ('seller', 'partner', 'admin', 'deboarded')),
    referral_code TEXT DEFAULT NULL,
    commission_percent NUMERIC DEFAULT 0.5,
    kyc_status TEXT DEFAULT 'pending' CHECK (kyc_status IN ('pending', 'verified', 'rejected', 'none')),
    balance_inr NUMERIC DEFAULT 0,
    bank_details JSONB DEFAULT '{}'::jsonb,
    referred_by_agent_id UUID REFERENCES users(id) ON DELETE SET NULL,
    deboarded_at TIMESTAMPTZ DEFAULT NULL,
    last_settled_at TIMESTAMPTZ DEFAULT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- Fast lookup indexes
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_referral_code ON users(referral_code);
CREATE INDEX IF NOT EXISTS idx_users_role ON users(role);

-- 2. SETTINGS TABLE (Single row system config)
CREATE TABLE IF NOT EXISTS settings (
    id INT PRIMARY KEY DEFAULT 1,
    exchange_rate NUMERIC DEFAULT 92.5,
    partner_rate NUMERIC DEFAULT 0.50,
    selling_rate NUMERIC DEFAULT 93.5,
    default_agent_id UUID REFERENCES users(id) ON DELETE SET NULL,
    support_telegram_seller TEXT DEFAULT 'https://t.me/G_777_bot',
    support_telegram_agent TEXT DEFAULT 'https://t.me/G_777_agent_desk',
    support_notice TEXT DEFAULT '24x7 Official Telegram Support Desk Active',
    telegram_link TEXT DEFAULT 'https://t.me/ugi777_official',
    wallets JSONB DEFAULT '{"TRC20":"","BEP20":"","ERC20":"","SOL":""}'::jsonb,
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Runtime settings used by the backend/admin panel.
ALTER TABLE settings ADD COLUMN IF NOT EXISTS public_portal_url TEXT DEFAULT '';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS hawala_channel TEXT DEFAULT 'telegram';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS hawala_telegram_handle TEXT DEFAULT 'G_777_hawala_desk';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS hawala_whatsapp_number TEXT DEFAULT '+919876543210';
ALTER TABLE settings ADD COLUMN IF NOT EXISTS hawala_min_limit NUMERIC DEFAULT 2000;

-- Insert initial settings row if not exists
INSERT INTO settings (id, exchange_rate, partner_rate, selling_rate)
VALUES (1, 92.5, 0.50, 93.5)
ON CONFLICT (id) DO NOTHING;

-- 3. TRANSACTIONS / DEPOSITS TABLE
CREATE TABLE IF NOT EXISTS transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    amount_usdt NUMERIC NOT NULL,
    rate_locked_inr NUMERIC NOT NULL,
    network TEXT NOT NULL,
    tx_hash TEXT UNIQUE NOT NULL,
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'verified', 'approved', 'paid', 'rejected')),
    partner_id UUID REFERENCES users(id) ON DELETE SET NULL,
    commission_amount NUMERIC DEFAULT 0,
    payout JSONB DEFAULT '{}'::jsonb,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_tx_user_id ON transactions(user_id);
CREATE INDEX IF NOT EXISTS idx_tx_partner_id ON transactions(partner_id);
CREATE INDEX IF NOT EXISTS idx_tx_status ON transactions(status);

-- 4. WITHDRAWALS TABLE (Partner payouts)
CREATE TABLE IF NOT EXISTS withdrawals (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    partner_id UUID REFERENCES users(id) ON DELETE CASCADE,
    amount_usdt NUMERIC DEFAULT 0,
    amount_inr NUMERIC NOT NULL,
    payout_method TEXT DEFAULT 'BANK_TRANSFER',
    bank_details JSONB DEFAULT '{}'::jsonb,
    reference TEXT DEFAULT '',
    status TEXT NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'paid', 'rejected')),
    created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_withdrawals_partner_id ON withdrawals(partner_id);

-- Keep RLS enabled. The backend uses the private PostgreSQL connection/service key.
ALTER TABLE users ENABLE ROW LEVEL SECURITY;
ALTER TABLE settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE withdrawals ENABLE ROW LEVEL SECURITY;
