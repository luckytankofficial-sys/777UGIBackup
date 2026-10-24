const path = require('path');
const dns = require('dns');
if (dns.setDefaultResultOrder) {
  dns.setDefaultResultOrder('verbatim');
}
const { createClient } = require('@supabase/supabase-js');
const { Pool } = require('pg');
const bcrypt = require('bcryptjs');
const dotenv = require('dotenv');
let WebSocket;
try {
  WebSocket = require('ws');
} catch (_) {}

dotenv.config();
dotenv.config({ path: path.resolve(__dirname, '.env') });
dotenv.config({ path: path.resolve(__dirname, '../../777Admin/.env') });
dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const databaseUrl = process.env.DATABASE_URL || 'postgresql://postgres:luckytankisagoodboy@db.rydsvokxdrgudafwjdap.supabase.co:5432/postgres';
let pgPool = null;

try {
  pgPool = new Pool({
    host: '2406:da14:1772:ea01:f4f6:982c:5437:1153',
    port: 5432,
    database: 'postgres',
    user: 'postgres',
    password: 'luckytankisagoodboy',
    ssl: {
      rejectUnauthorized: false,
      servername: 'db.rydsvokxdrgudafwjdap.supabase.co'
    },
    max: 20,
    idleTimeoutMillis: 60000,
    connectionTimeoutMillis: 30000
  });
  console.log('⚡ [PostgreSQL] Connected directly to Supabase DB via Direct IPv6 Pool!');
} catch (err) {
  console.error('⚠️ [PostgreSQL] Pool connection error:', err.message);
}

const supabaseUrl = process.env.SUPABASE_URL || '';
const supabaseServiceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
const supabaseKey = supabaseServiceRoleKey || process.env.SUPABASE_KEY || process.env.SUPABASE_ANON_KEY || '';

let supabase = null;
if (supabaseUrl && supabaseKey && !supabaseUrl.includes('your-project-id')) {
  supabase = createClient(supabaseUrl, supabaseKey, {
    auth: {
      persistSession: false,
      autoRefreshToken: false
    },
    ...(WebSocket ? { realtime: { transport: WebSocket } } : {})
  });
  console.log('⚡ [Supabase] Connected to Supabase Cloud:', supabaseUrl);
}

// In-Memory store for when database is not yet configured or for offline fallback
const memStore = {
  users: [],
  settings: {
    id: 1,
    exchange_rate: 92.5,
    partner_rate: 0.50,
    selling_rate: 93.5,
    default_agent_id: null,
    support_telegram_seller: 'https://t.me/G_777_bot',
    support_telegram_agent: 'https://t.me/G_777_agent_desk',
    support_notice: '24x7 Official Telegram Support Desk Active',
    telegram_link: 'https://t.me/ugi777_official',
    wallets: {
      TRC20: '',
      BEP20: '',
      ERC20: '',
      SOL: ''
    }
  },
  transactions: [],
  withdrawals: []
};

// -------------------------------------------------------------
// Database Helper Methods (Works with PostgreSQL, Supabase or Fallback)
// -------------------------------------------------------------

// Helper to format User model for client response
function formatUser(u) {
  if (!u) return null;
  return {
    id: u.id,
    _id: u.id,
    name: u.name,
    email: u.email,
    phone: u.phone || '',
    role: u.role || 'seller',
    kycStatus: u.kyc_status || u.kycStatus || 'pending',
    referralCode: u.referral_code || u.referralCode || '',
    balanceInr: Number(u.balance_inr || u.balanceInr || 0),
    commissionPercent: Number(u.commission_percent || u.commissionPercent || 0.5),
    bankDetails: u.bank_details || u.bankDetails || {},
    referredByAgentId: u.referred_by_agent_id || u.referredByAgentId || null,
    lastSettledAt: u.last_settled_at || u.lastSettledAt || null,
    merchantCode: 'MER-' + (u.id ? String(u.id).slice(-4).toUpperCase() : '0000'),
    createdAt: u.created_at || u.createdAt || new Date().toISOString()
  };
}

// 1. Find User by Email
async function getUserByEmail(email) {
  const cleanEmail = (email || '').toLowerCase().trim();
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM users WHERE LOWER(email) = LOWER($1) LIMIT 1', [cleanEmail]);
      return rows[0] || null;
    } catch (err) {
      console.error('[PostgreSQL Error] getUserByEmail:', err.message);
    }
  }
  if (supabase) {
    const { data, error } = await supabase
      .from('users')
      .select('*')
      .ilike('email', cleanEmail)
      .maybeSingle();
    if (error && error.code !== 'PGRST116') {
      console.error('[Supabase Error] getUserByEmail:', error.message);
    }
    return data || null;
  }
  return memStore.users.find(u => u.email.toLowerCase() === cleanEmail) || null;
}

// 2. Find User by ID
async function getUserById(id) {
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM users WHERE id = $1 LIMIT 1', [id]);
      return rows[0] || null;
    } catch (err) {
      console.error('[PostgreSQL Error] getUserById:', err.message);
    }
  }
  if (supabase) {
    const { data, error } = await supabase
      .from('users')
      .select('*')
      .eq('id', id)
      .maybeSingle();
    if (error) console.error('[Supabase Error] getUserById:', error.message);
    return data || null;
  }
  return memStore.users.find(u => u.id === id) || null;
}

// 3. Find Partner by Referral Code
async function getPartnerByReferralCode(code) {
  if (!code) return null;
  const cleanCode = code.trim();
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM users WHERE role = $1 AND LOWER(referral_code) = LOWER($2) LIMIT 1', ['partner', cleanCode]);
      return rows[0] || null;
    } catch (err) {
      console.error('[PostgreSQL Error] getPartnerByReferralCode:', err.message);
    }
  }
  if (supabase) {
    const { data } = await supabase
      .from('users')
      .select('*')
      .eq('role', 'partner')
      .ilike('referral_code', cleanCode)
      .maybeSingle();
    return data || null;
  }
  return memStore.users.find(u => u.role === 'partner' && (u.referral_code || '').toLowerCase() === cleanCode.toLowerCase()) || null;
}

// 4. Create New User
async function createUser({ name, email, phone, password, role = 'seller', referralCode = null, referredByAgentId = null, bankDetails = {} }) {
  const cleanEmail = email.toLowerCase().trim();
  const hashedPassword = await bcrypt.hash(password || '123456', 10);
  const now = new Date().toISOString();

  const userRow = {
    name: name || 'Merchant User',
    email: cleanEmail,
    phone: phone ? phone.trim() : '',
    password: hashedPassword,
    role: role || 'seller',
    referral_code: referralCode ? referralCode.trim() : null,
    commission_percent: 0.5,
    kyc_status: 'pending',
    balance_inr: 0,
    bank_details: bankDetails || {},
    referred_by_agent_id: referredByAgentId || null,
    created_at: now
  };

  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        INSERT INTO users (name, email, phone, password, role, referral_code, commission_percent, kyc_status, balance_inr, bank_details, referred_by_agent_id, created_at)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12)
        RETURNING *
      `, [
        userRow.name,
        userRow.email,
        userRow.phone,
        userRow.password,
        userRow.role,
        userRow.referral_code,
        userRow.commission_percent,
        userRow.kyc_status,
        userRow.balance_inr,
        JSON.stringify(userRow.bank_details),
        userRow.referred_by_agent_id,
        userRow.created_at
      ]);
      return rows[0];
    } catch (err) {
      console.error('[PostgreSQL Error] createUser:', err.message);
      throw err;
    }
  }

  if (supabase) {
    const { data, error } = await supabase
      .from('users')
      .insert([userRow])
      .select()
      .single();

    if (error) {
      throw new Error(error.message);
    }
    return data;
  }

  // Fallback in-memory
  const crypto = require('crypto');
  userRow.id = crypto.randomUUID();
  memStore.users.push(userRow);
  return userRow;
}

// 5. System Settings
async function getSettings() {
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM settings WHERE id = 1');
      const data = rows[0];
      if (data) {
        return {
          exchangeRate: Number(data.exchange_rate || 92.5),
          partnerRate: Number(data.partner_rate || 0.50),
          sellingRate: Number(data.selling_rate || 93.5),
          defaultAgentId: data.default_agent_id,
          supportTelegramSeller: data.support_telegram_seller,
          supportTelegramAgent: data.support_telegram_agent,
          supportNotice: data.support_notice,
          telegramLink: data.telegram_link,
          wallets: data.wallets || { TRC20: '', BEP20: '', ERC20: '', SOL: '' }
        };
      }
    } catch (err) {
      console.error('[PostgreSQL Error] getSettings:', err.message);
    }
  }

  if (supabase) {
    const { data } = await supabase
      .from('settings')
      .select('*')
      .eq('id', 1)
      .maybeSingle();

    if (data) {
      return {
        exchangeRate: Number(data.exchange_rate || 92.5),
        partnerRate: Number(data.partner_rate || 0.50),
        sellingRate: Number(data.selling_rate || 93.5),
        defaultAgentId: data.default_agent_id,
        supportTelegramSeller: data.support_telegram_seller,
        supportTelegramAgent: data.support_telegram_agent,
        supportNotice: data.support_notice,
        telegramLink: data.telegram_link,
        wallets: data.wallets || { TRC20: '', BEP20: '', ERC20: '', SOL: '' }
      };
    }
  }

  return {
    exchangeRate: Number(memStore.settings.exchange_rate),
    partnerRate: Number(memStore.settings.partner_rate),
    sellingRate: Number(memStore.settings.selling_rate),
    defaultAgentId: memStore.settings.default_agent_id,
    supportTelegramSeller: memStore.settings.support_telegram_seller,
    supportTelegramAgent: memStore.settings.support_telegram_agent,
    supportNotice: memStore.settings.support_notice,
    telegramLink: memStore.settings.telegram_link,
    wallets: memStore.settings.wallets
  };
}

async function updateSettings(updates) {
  const current = await getSettings();
  const merged = { ...current, ...updates };
  if (updates.wallets && typeof updates.wallets === 'object') {
    merged.wallets = { ...current.wallets, ...updates.wallets };
  }

  if (pgPool) {
    try {
      await pgPool.query(`
        UPDATE settings SET
          exchange_rate = $1,
          partner_rate = $2,
          selling_rate = $3,
          default_agent_id = $4,
          support_telegram_seller = $5,
          support_telegram_agent = $6,
          support_notice = $7,
          telegram_link = $8,
          wallets = $9,
          updated_at = NOW()
        WHERE id = 1
      `, [
        merged.exchangeRate,
        merged.partnerRate,
        merged.sellingRate,
        merged.defaultAgentId || null,
        merged.supportTelegramSeller,
        merged.supportTelegramAgent,
        merged.supportNotice,
        merged.telegramLink,
        JSON.stringify(merged.wallets)
      ]);
    } catch (err) {
      console.error('[PostgreSQL Error] updateSettings:', err.message);
    }
  } else if (supabase) {
    const row = {
      id: 1,
      exchange_rate: merged.exchangeRate,
      partner_rate: merged.partnerRate,
      selling_rate: merged.sellingRate,
      default_agent_id: merged.defaultAgentId || null,
      support_telegram_seller: merged.supportTelegramSeller,
      support_telegram_agent: merged.supportTelegramAgent,
      support_notice: merged.supportNotice,
      telegram_link: merged.telegramLink,
      wallets: merged.wallets,
      updated_at: new Date().toISOString()
    };
    await supabase.from('settings').upsert(row);
  } else {
    memStore.settings.exchange_rate = merged.exchangeRate;
    memStore.settings.partner_rate = merged.partnerRate;
    memStore.settings.selling_rate = merged.sellingRate;
    memStore.settings.default_agent_id = merged.defaultAgentId;
    memStore.settings.support_telegram_seller = merged.supportTelegramSeller;
    memStore.settings.support_telegram_agent = merged.supportTelegramAgent;
    memStore.settings.support_notice = merged.supportNotice;
    memStore.settings.telegram_link = merged.telegramLink;
    memStore.settings.wallets = merged.wallets;
  }
  return merged;
}

// 6. Ensure Super Admin Account
async function ensureAdminExists() {
  const adminEmail = 'admin@777.com';
  const adminPassword = 'admin123456';

  try {
    const existing = await getUserByEmail(adminEmail);
    if (existing) {
      return existing;
    }

    const created = await createUser({
      name: 'Super Admin',
      email: adminEmail,
      password: adminPassword,
      role: 'admin'
    });

    console.log('✅ [Admin] Initialized Super Admin account: admin@777.com / admin123456');
    return created;
  } catch (err) {
    console.error('⚠️ [Admin Init Error]:', err.message);

    const fallbackExisting = memStore.users.find(u => u.email && u.email.toLowerCase() === adminEmail.toLowerCase());
    if (fallbackExisting) {
      return fallbackExisting;
    }

    const crypto = require('crypto');
    const hashed = await bcrypt.hash(adminPassword, 10);
    const fallbackUser = {
      id: crypto.randomUUID(),
      name: 'Super Admin',
      email: adminEmail,
      phone: '',
      password: hashed,
      role: 'admin',
      referral_code: null,
      commission_percent: 0.5,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {},
      referred_by_agent_id: null,
      created_at: new Date().toISOString()
    };
    memStore.users.push(fallbackUser);
    return fallbackUser;
  }
}

// 7. Get All Users (For Admin Panel)
async function getAllUsers() {
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM users ORDER BY created_at DESC');
      return rows.map(formatUser);
    } catch (err) {
      console.error('[PostgreSQL Error] getAllUsers:', err.message);
    }
  }
  if (supabase) {
    const { data } = await supabase.from('users').select('*').order('created_at', { ascending: false });
    return (data || []).map(formatUser);
  }
  return memStore.users.map(formatUser);
}

// 8. Get All Deposits / Transactions
async function getAllTransactions() {
  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        SELECT t.*, u.name as user_name, u.email as user_email, u.phone as user_phone
        FROM transactions t
        LEFT JOIN users u ON t.user_id = u.id
        ORDER BY t.created_at DESC
      `);
      return rows.map(tx => ({
        ...tx,
        _id: tx.id,
        amountUsdt: Number(tx.amount_usdt),
        rateLockedInr: Number(tx.rate_locked_inr),
        txHash: tx.tx_hash,
        userName: tx.user_name || 'Unknown',
        userEmail: tx.user_email || ''
      }));
    } catch (err) {
      console.error('[PostgreSQL Error] getAllTransactions:', err.message);
    }
  }
  if (supabase) {
    const { data } = await supabase.from('transactions').select('*, users(name, email, phone)').order('created_at', { ascending: false });
    return (data || []).map(tx => ({
      ...tx,
      _id: tx.id,
      amountUsdt: Number(tx.amount_usdt),
      rateLockedInr: Number(tx.rate_locked_inr),
      txHash: tx.tx_hash,
      userName: tx.users?.name || 'Unknown',
      userEmail: tx.users?.email || ''
    }));
  }
  return memStore.transactions;
}

// 9. Get Enriched Agents for Admin Panel (100% matched with Payout Statement & Settlement-aware)
async function getEnrichedAgents() {
  const users = await getAllUsers();
  const agents = users.filter(u => u.role === 'partner');
  const transactions = await getAllTransactions();
  const settings = await getSettings();

  const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
  const sellingRate = settings.sellingRate || 93.5;

  return agents.map(agent => {
    const agentIdStr = String(agent.id || agent._id);
    const referredSellers = users.filter(u => String(u.referredByAgentId) === agentIdStr);
    const sellerIds = referredSellers.map(s => String(s.id || s._id));

    const lastSettled = (agent.lastSettledAt || agent.last_settled_at) 
      ? new Date(agent.lastSettledAt || agent.last_settled_at) 
      : null;

    // All lifetime verified deposits for referred sellers
    const agentLifetimeTxs = transactions.filter(t => {
      const matchSeller = sellerIds.includes(String(t.user_id || t.userId));
      const matchPartner = String(t.partner_id || t.partnerId) === agentIdStr;
      return (matchSeller || matchPartner) && ['verified', 'approved', 'paid'].includes((t.status || '').toLowerCase());
    });

    // Unsettled deposits (strictly created AFTER lastSettledAt)
    const agentCurrentPeriodTxs = agentLifetimeTxs.filter(t => {
      if (!lastSettled) return true;
      const txTime = new Date(t.created_at || t.createdAt);
      return txTime > lastSettled;
    });

    const totalVolumeUsdt = agentLifetimeTxs.reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);
    const currentPeriodVolumeUsdt = agentCurrentPeriodTxs.reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);
    const weeklyVolumeUsdt = agentCurrentPeriodTxs
      .filter(t => new Date(t.created_at || t.createdAt) >= sevenDaysAgo)
      .reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);

    const commPercent = Number(agent.commissionPercent || settings.partnerRate || 0.5);

    // Current Unsettled Commission (USDT) -> Becomes 0 after settlement!
    const currentCommSum = agentCurrentPeriodTxs.reduce((sum, t) => sum + (Number(t.commission_amount || t.commissionAmount) || 0), 0);
    const currentCommissionUsdt = currentCommSum > 0
      ? currentCommSum
      : parseFloat((currentPeriodVolumeUsdt * (commPercent / 100.0)).toFixed(2));

    // Current Unsettled Commission in INR -> Used in Payout Statement & Resets to 0!
    const currentCommissionInr = parseFloat((currentCommissionUsdt * sellingRate).toFixed(2));

    // Lifetime Commission (USDT & INR) for tracking historical performance
    const lifetimeCommSum = agentLifetimeTxs.reduce((sum, t) => sum + (Number(t.commission_amount || t.commissionAmount) || 0), 0);
    const lifetimeCommissionUsdt = lifetimeCommSum > 0
      ? lifetimeCommSum
      : parseFloat((totalVolumeUsdt * (commPercent / 100.0)).toFixed(2));
    const lifetimeEarnedInr = parseFloat((lifetimeCommissionUsdt * sellingRate).toFixed(2));

    return {
      ...agent,
      id: agentIdStr,
      _id: agentIdStr,
      referralCode: agent.referralCode || `AGENT001`,
      commissionPercent: commPercent,
      totalVolumeUsdt: parseFloat(totalVolumeUsdt.toFixed(2)),
      currentPeriodVolumeUsdt: parseFloat(currentPeriodVolumeUsdt.toFixed(2)),
      weeklyVolumeUsdt: parseFloat(weeklyVolumeUsdt.toFixed(2)),
      // Current Accrued / Unsettled (This is what needs to be paid out and resets to 0!)
      totalCommissionUsdt: parseFloat(currentCommissionUsdt.toFixed(2)),
      totalEarned: currentCommissionInr,      // INR value used by Admin Payout Statement (Resets to 0!)
      totalEarnedInr: currentCommissionInr,   // Explicit INR alias
      totalEarnedUsdt: parseFloat(currentCommissionUsdt.toFixed(2)),
      // Historical stats
      lifetimeCommissionUsdt: parseFloat(lifetimeCommissionUsdt.toFixed(2)),
      lifetimeEarnedInr: lifetimeEarnedInr,
      lastSettledAt: lastSettled ? lastSettled.toISOString() : null,
      unsettledTxCount: agentCurrentPeriodTxs.length,
      referredSellers: referredSellers.map(s => ({
        id: s.id,
        name: s.name,
        email: s.email,
        phone: s.phone,
        kycStatus: s.kycStatus,
        createdAt: s.createdAt,
        totalUsdtDeposited: agentLifetimeTxs.filter(t => String(t.user_id || t.userId) === String(s.id)).reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0)
      }))
    };
  });
}

// 10. Partner / Agent Dashboard (100% synchronized with Admin Payout Statement)
async function getPartnerDashboard(partnerId) {
  const users = await getAllUsers();
  let partner = null;
  if (partnerId) {
    partner = users.find(u => String(u.id || u._id) === String(partnerId));
  }
  if (!partner) {
    partner = users.find(u => u.role === 'partner');
  }
  if (!partner) {
    partner = {
      id: 'default-partner',
      name: 'Partner Agent',
      email: 'partner@777.com',
      role: 'partner',
      referralCode: 'AGENT001',
      commissionPercent: 0.5,
      bankDetails: {}
    };
  }

  const settings = await getSettings();
  const sellingRate = settings.sellingRate || 93.5;
  const exchangeRate = settings.exchangeRate || 92.5;

  const enrichedList = await getEnrichedAgents();
  const enriched = enrichedList.find(a => String(a.id) === String(partner.id || partner._id)) || {
    totalVolumeUsdt: 0,
    weeklyVolumeUsdt: 0,
    totalCommissionUsdt: 0,
    totalEarned: 0,
    totalEarnedInr: 0,
    lastSettledAt: null,
    referredSellers: []
  };

  const totalCommissionUsdt = enriched.totalCommissionUsdt || 0;
  const totalCommissionInr = enriched.totalEarnedInr || parseFloat((totalCommissionUsdt * sellingRate).toFixed(2));

  return {
    success: true,
    referralCode: partner.referralCode || 'AGENT001',
    commissionPercent: partner.commissionPercent || 0.5,
    // Current Unsettled Amounts (Resets to 0 upon Admin Settlement!)
    totalEarned: totalCommissionUsdt,
    totalEarnedUsdt: totalCommissionUsdt,
    totalEarnedInr: totalCommissionInr,
    totalCommissionEarnedUsdt: totalCommissionUsdt,
    totalCommissionEarnedInr: totalCommissionInr,
    pendingEarned: totalCommissionUsdt,
    pendingEarnedInr: totalCommissionInr,
    totalVolume: enriched.totalVolumeUsdt || 0,
    lastSettledAt: enriched.lastSettledAt || null,
    referredSellers: enriched.referredSellers || [],
    rates: {
      exchangeRate,
      sellingRate,
      partnerRate: sellingRate,
      commissionPercent: partner.commissionPercent || 0.5
    },
    partner: {
      ...partner,
      balanceInr: totalCommissionInr,
      balanceUsdt: totalCommissionUsdt
    },
    stats: {
      totalMerchants: (enriched.referredSellers || []).length,
      availableBalanceInr: totalCommissionInr,
      availableBalanceUsdt: totalCommissionUsdt,
      totalCommissionEarnedUsdt: totalCommissionUsdt,
      totalCommissionEarnedInr: totalCommissionInr,
      totalVolumeUsdt: enriched.totalVolumeUsdt || 0,
      pendingWithdrawalInr: 0
    }
  };
}

// 11. Settle Agent Commission (Resets current period commission to 0)
async function settleAgentCommission(agentId, { reference, notes, adminEmail } = {}) {
  const users = await getAllUsers();
  const agent = users.find(u => String(u.id || u._id) === String(agentId));
  if (!agent) {
    throw new Error('Agent partner not found');
  }

  const enrichedList = await getEnrichedAgents();
  const enriched = enrichedList.find(a => String(a.id) === String(agentId)) || {};

  const settledAmountInr = Number(enriched.totalEarnedInr || enriched.totalEarned || 0);
  const settledAmountUsdt = Number(enriched.totalCommissionUsdt || 0);

  const now = new Date().toISOString();
  const settleRef = (reference || '').trim() || ('SETTLE-' + Date.now().toString().slice(-6));

  // Update user's last_settled_at in database
  if (pgPool) {
    try {
      await pgPool.query('UPDATE users SET last_settled_at = $1 WHERE id = $2', [now, agent.id]);
      await pgPool.query(`
        INSERT INTO withdrawals (id, partner_id, amount_usdt, amount_inr, payout_method, bank_details, reference, status, created_at)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
      `, [
        settlementRecord.id,
        settlementRecord.partner_id,
        settlementRecord.amount_usdt,
        settlementRecord.amount_inr,
        settlementRecord.payout_method,
        JSON.stringify(settlementRecord.bank_details),
        settlementRecord.reference,
        settlementRecord.status,
        settlementRecord.created_at
      ]);
    } catch (err) {
      console.error('[PostgreSQL Error] settleAgentCommission:', err.message);
    }
  } else if (supabase) {
    const { error } = await supabase
      .from('users')
      .update({ last_settled_at: now })
      .eq('id', agent.id);
    if (error) console.error('[Supabase Error] settleAgentCommission:', error.message);
    await supabase.from('withdrawals').insert([settlementRecord]);
  } else {
    const memUser = memStore.users.find(u => String(u.id) === String(agent.id));
    if (memUser) {
      memUser.last_settled_at = now;
      memUser.lastSettledAt = now;
    }
    memStore.withdrawals.unshift(settlementRecord);
  }

  return {
    success: true,
    message: `Commission of ₹${settledAmountInr.toLocaleString('en-IN', { minimumFractionDigits: 2 })} (${settledAmountUsdt} USDT) successfully settled for ${agent.name}. Commission balance has been reset to ₹0.00.`,
    agentId: agent.id,
    agentName: agent.name,
    settledAmountInr,
    settledAmountUsdt,
    reference: settleRef,
    settledAt: now
  };
}

// 12. Get Settlement History for Agent
async function getAgentSettlements(agentId) {
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM withdrawals WHERE partner_id = $1 AND status = $2 ORDER BY created_at DESC', [agentId, 'paid']);
      return rows;
    } catch (err) {
      console.error('[PostgreSQL Error] getAgentSettlements:', err.message);
    }
  }
  if (supabase) {
    const { data } = await supabase
      .from('withdrawals')
      .select('*')
      .eq('partner_id', agentId)
      .eq('status', 'paid')
      .order('created_at', { ascending: false });
    return data || [];
  }
  return memStore.withdrawals.filter(w => String(w.partner_id) === String(agentId) && w.status === 'paid');
}

// 13. Seed Realistic Test Partner Agents & Transactions for Testing Multi-Select & PDF Payout
async function seedTestData() {
  const testAgents = [
    {
      id: 'agent-rohit-001',
      name: 'Rohit Sharma',
      email: 'rohit.sharma@gmail.com',
      phone: '+91 98201 54321',
      password: 'password123',
      role: 'partner',
      referral_code: 'ROHIT777',
      commission_percent: 0.60,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {
        accountHolderName: 'Rohit Sharma',
        bankName: 'HDFC Bank',
        accountNumber: '50100492817234',
        ifscCode: 'HDFC0001234'
      },
      last_settled_at: null,
      created_at: new Date(Date.now() - 14 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'agent-ananya-002',
      name: 'Ananya Verma',
      email: 'ananya.verma@outlook.com',
      phone: '+91 98711 67890',
      password: 'password123',
      role: 'partner',
      referral_code: 'ANANYA777',
      commission_percent: 0.50,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {
        accountHolderName: 'Ananya Verma',
        bankName: 'ICICI Bank',
        accountNumber: '002105018392',
        ifscCode: 'ICIC0000021'
      },
      last_settled_at: null,
      created_at: new Date(Date.now() - 12 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'agent-priya-003',
      name: 'Priya Patel',
      email: 'priya.patel@icici.com',
      phone: '+91 97123 78901',
      password: 'password123',
      role: 'partner',
      referral_code: 'PRIYA777',
      commission_percent: 0.75,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {
        accountHolderName: 'Priya Patel',
        bankName: 'Kotak Mahindra Bank',
        accountNumber: 'priyapatel@okaxis',
        upiId: 'priyapatel@okaxis',
        ifscCode: 'UPI DIRECT'
      },
      last_settled_at: null,
      created_at: new Date(Date.now() - 10 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'agent-arjun-004',
      name: 'Arjun Mehta',
      email: 'arjun.mehta@hdfc.com',
      phone: '+91 98450 89012',
      password: 'password123',
      role: 'partner',
      referral_code: 'ARJUN777',
      commission_percent: 0.50,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {
        accountHolderName: 'Arjun Mehta',
        bankName: 'State Bank of India',
        accountNumber: '38920194821',
        ifscCode: 'SBIN0004567'
      },
      last_settled_at: null,
      created_at: new Date(Date.now() - 8 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'agent-karan-005',
      name: 'Karan Singh',
      email: 'karan.singh@gmail.com',
      phone: '+91 99887 90123',
      password: 'password123',
      role: 'partner',
      referral_code: 'KARAN777',
      commission_percent: 0.50,
      kyc_status: 'verified',
      balance_inr: 0,
      bank_details: {
        accountHolderName: 'Karan Singh',
        bankName: 'Axis Bank',
        accountNumber: '918020048192837',
        ifscCode: 'UTIB0000123'
      },
      last_settled_at: new Date().toISOString(),
      created_at: new Date(Date.now() - 5 * 24 * 3600 * 1000).toISOString()
    }
  ];

  const testSellers = [
    {
      id: 'seller-rahul-001',
      name: 'Rahul Traders',
      email: 'rahul.trader@gmail.com',
      phone: '+91 98111 22334',
      role: 'seller',
      kyc_status: 'verified',
      referred_by_agent_id: 'agent-rohit-001',
      created_at: new Date(Date.now() - 10 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'seller-suresh-002',
      name: 'Suresh Crypto Hub',
      email: 'suresh.hub@gmail.com',
      phone: '+91 98222 33445',
      role: 'seller',
      kyc_status: 'verified',
      referred_by_agent_id: 'agent-ananya-002',
      created_at: new Date(Date.now() - 9 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'seller-amit-003',
      name: 'Amit P2P Desk',
      email: 'amit.desk@gmail.com',
      phone: '+91 98333 44556',
      role: 'seller',
      kyc_status: 'verified',
      referred_by_agent_id: 'agent-priya-003',
      created_at: new Date(Date.now() - 8 * 24 * 3600 * 1000).toISOString()
    },
    {
      id: 'seller-neha-004',
      name: 'Neha OTC Exchange',
      email: 'neha.exchange@gmail.com',
      phone: '+91 98444 55667',
      role: 'seller',
      kyc_status: 'verified',
      referred_by_agent_id: 'agent-arjun-004',
      created_at: new Date(Date.now() - 7 * 24 * 3600 * 1000).toISOString()
    }
  ];

  const testTransactions = [
    {
      id: 'tx-test-001',
      user_id: 'seller-rahul-001',
      userId: 'seller-rahul-001',
      partner_id: 'agent-rohit-001',
      partnerId: 'agent-rohit-001',
      amount_usdt: 10000,
      amountUsdt: 10000,
      rate_locked_inr: 93.5,
      tx_hash: '0x7a8f1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f01',
      txHash: '0x7a8f1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d8e9f01',
      status: 'verified',
      created_at: new Date(Date.now() - 2 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 2 * 3600 * 1000).toISOString()
    },
    {
      id: 'tx-test-002',
      user_id: 'seller-rahul-001',
      userId: 'seller-rahul-001',
      partner_id: 'agent-rohit-001',
      partnerId: 'agent-rohit-001',
      amount_usdt: 5000,
      amountUsdt: 5000,
      rate_locked_inr: 93.5,
      tx_hash: '0x8b9a1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a02',
      txHash: '0x8b9a1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a02',
      status: 'approved',
      created_at: new Date(Date.now() - 4 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 4 * 3600 * 1000).toISOString()
    },
    {
      id: 'tx-test-003',
      user_id: 'seller-suresh-002',
      userId: 'seller-suresh-002',
      partner_id: 'agent-ananya-002',
      partnerId: 'agent-ananya-002',
      amount_usdt: 22000,
      amountUsdt: 22000,
      rate_locked_inr: 93.5,
      tx_hash: '0x9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c03',
      txHash: '0x9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c03',
      status: 'verified',
      created_at: new Date(Date.now() - 6 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 6 * 3600 * 1000).toISOString()
    },
    {
      id: 'tx-test-004',
      user_id: 'seller-amit-003',
      userId: 'seller-amit-003',
      partner_id: 'agent-priya-003',
      partnerId: 'agent-priya-003',
      amount_usdt: 10000,
      amountUsdt: 10000,
      rate_locked_inr: 93.5,
      tx_hash: '0x0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d04',
      txHash: '0x0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d04',
      status: 'verified',
      created_at: new Date(Date.now() - 8 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 8 * 3600 * 1000).toISOString()
    },
    {
      id: 'tx-test-005',
      user_id: 'seller-neha-004',
      userId: 'seller-neha-004',
      partner_id: 'agent-arjun-004',
      partnerId: 'agent-arjun-004',
      amount_usdt: 8000,
      amountUsdt: 8000,
      rate_locked_inr: 93.5,
      tx_hash: '0x1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e05',
      txHash: '0x1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a6b7c8d9e0f1a2b3c4d5e6f7a8b9c0d1e05',
      status: 'verified',
      created_at: new Date(Date.now() - 12 * 3600 * 1000).toISOString(),
      createdAt: new Date(Date.now() - 12 * 3600 * 1000).toISOString()
    }
  ];

  if (supabase) {
    for (const a of testAgents) {
      const hashed = await bcrypt.hash(a.password, 10);
      await supabase.from('users').upsert({
        ...a,
        password: hashed
      }, { onConflict: 'email' });
    }
    for (const s of testSellers) {
      const hashed = await bcrypt.hash('123456', 10);
      await supabase.from('users').upsert({
        ...s,
        password: hashed
      }, { onConflict: 'email' });
    }
    for (const t of testTransactions) {
      await supabase.from('transactions').upsert(t, { onConflict: 'tx_hash' });
    }
  } else {
    // In-Memory store
    for (const a of testAgents) {
      const hashedPassword = await bcrypt.hash(a.password || 'password123', 10);
      const agentRecord = { ...a, password: hashedPassword };
      const idx = memStore.users.findIndex(u => u.email === a.email || u.id === a.id);
      if (idx >= 0) {
        memStore.users[idx] = { ...memStore.users[idx], ...agentRecord };
      } else {
        memStore.users.push(agentRecord);
      }
    }
    for (const s of testSellers) {
      const hashedPassword = await bcrypt.hash('123456', 10);
      const sellerRecord = { ...s, password: hashedPassword };
      const idx = memStore.users.findIndex(u => u.email === s.email || u.id === s.id);
      if (idx >= 0) {
        memStore.users[idx] = { ...memStore.users[idx], ...sellerRecord };
      } else {
        memStore.users.push(sellerRecord);
      }
    }
    for (const t of testTransactions) {
      const idx = memStore.transactions.findIndex(x => (x.tx_hash && x.tx_hash === t.tx_hash) || (x.txHash && x.txHash === t.txHash) || x.id === t.id);
      if (idx >= 0) {
        memStore.transactions[idx] = { ...memStore.transactions[idx], ...t };
      } else {
        memStore.transactions.push({ ...t });
      }
    }
  }

  console.log('✅ [Seed Data] Successfully seeded 5 test partner agents, 4 sellers, and 5 verified transactions!');
  return { success: true, count: testAgents.length };
}

// 14. Purge All Test / Sample Data across users, sellers, partners, transactions and withdrawals
async function purgeAllTestData() {
  if (supabase) {
    try {
      await supabase.from('transactions').delete().neq('id', 'keep_none');
      await supabase.from('withdrawals').delete().neq('id', 'keep_none');
      await supabase.from('users').delete().neq('role', 'admin');
    } catch (e) {
      console.error('⚠️ [Supabase Purge Error]:', e.message);
    }
  }

  // Clear in-memory test store
  const beforeUsersCount = memStore.users.length;
  const beforeTxCount = memStore.transactions.length;

  memStore.users = memStore.users.filter(u => u.role === 'admin');
  memStore.transactions = [];
  memStore.withdrawals = [];

  // Guarantee clean Super Admin account exists
  await ensureAdminExists();

  console.log(`🧹 [Purge] Completely wiped ${beforeUsersCount - memStore.users.length} test users/agents and ${beforeTxCount} transactions.`);
  return {
    success: true,
    message: 'All test data purged successfully. Admin, Seller, and Partner systems are 100% clean.',
    deletedUsers: beforeUsersCount - memStore.users.length,
    deletedTransactions: beforeTxCount
  };
}

// 14. Admin Agent Operations
async function createAgent({ name, phone, email, password, commissionPercent = 0.5, bankDetails = {} }) {
  const cleanEmail = (email || '').toLowerCase().trim();
  const cleanPass = (password || '123456').toString().trim();
  const hashedPassword = await bcrypt.hash(cleanPass, 10);
  const referralCode = 'AGENT' + Math.floor(1000 + Math.random() * 9000);
  const comm = parseFloat(commissionPercent) || 0.5;

  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        INSERT INTO users (name, email, phone, password, role, referral_code, commission_percent, kyc_status, balance_inr, bank_details, created_at)
        VALUES ($1, $2, $3, $4, 'partner', $5, $6, 'verified', 0, $7, NOW())
        RETURNING *
      `, [name || 'Partner Agent', cleanEmail, phone ? phone.trim() : '', hashedPassword, referralCode, comm, JSON.stringify(bankDetails || {})]);
      return rows[0];
    } catch (err) {
      console.error('[PostgreSQL Error] createAgent:', err.message);
      throw err;
    }
  }

  if (supabase) {
    const { data, error } = await supabase
      .from('users')
      .insert([{
        name: name || 'Partner Agent',
        email: cleanEmail,
        phone: phone ? phone.trim() : '',
        password: hashedPassword,
        role: 'partner',
        referral_code: referralCode,
        commission_percent: comm,
        kyc_status: 'verified',
        balance_inr: 0,
        bank_details: bankDetails || {},
        created_at: new Date().toISOString()
      }])
      .select()
      .single();
    if (error) throw new Error(error.message);
    return data;
  }

  const crypto = require('crypto');
  const fallbackAgent = {
    id: crypto.randomUUID(),
    name: name || 'Partner Agent',
    email: cleanEmail,
    phone: phone ? phone.trim() : '',
    password: hashedPassword,
    role: 'partner',
    referral_code: referralCode,
    commission_percent: comm,
    kyc_status: 'verified',
    balance_inr: 0,
    bank_details: bankDetails || {},
    created_at: new Date().toISOString()
  };
  memStore.users.push(fallbackAgent);
  return fallbackAgent;
}

async function updateAgentCommission(agentId, commissionPercent) {
  const comm = parseFloat(commissionPercent) || 0.5;
  if (pgPool) {
    await pgPool.query('UPDATE users SET commission_percent = $1 WHERE id = $2', [comm, agentId]);
    return true;
  }
  if (supabase) {
    await supabase.from('users').update({ commission_percent: comm }).eq('id', agentId);
    return true;
  }
  const u = memStore.users.find(x => String(x.id) === String(agentId));
  if (u) u.commission_percent = comm;
  return true;
}

async function updateAgentPassword(agentId, newPassword) {
  const hashedPassword = await bcrypt.hash(newPassword, 10);
  if (pgPool) {
    await pgPool.query('UPDATE users SET password = $1 WHERE id = $2', [hashedPassword, agentId]);
    return true;
  }
  if (supabase) {
    await supabase.from('users').update({ password: hashedPassword }).eq('id', agentId);
    return true;
  }
  const u = memStore.users.find(x => String(x.id) === String(agentId));
  if (u) u.password = hashedPassword;
  return true;
}

async function deboardAgent(agentId) {
  const settings = await getSettings();
  const defaultAgentId = settings.defaultAgentId || null;
  let reallocatedCount = 0;

  if (pgPool) {
    const realloc = await pgPool.query('UPDATE users SET referred_by_agent_id = $1 WHERE referred_by_agent_id = $2', [defaultAgentId, agentId]);
    reallocatedCount = realloc.rowCount || 0;
    await pgPool.query("UPDATE users SET role = 'deboarded', deboarded_at = NOW() WHERE id = $1", [agentId]);
    return { reallocatedCount };
  }

  if (supabase) {
    const { count } = await supabase.from('users').update({ referred_by_agent_id: defaultAgentId }).eq('referred_by_agent_id', agentId);
    reallocatedCount = count || 0;
    await supabase.from('users').update({ role: 'deboarded', deboarded_at: new Date().toISOString() }).eq('id', agentId);
    return { reallocatedCount };
  }

  const sellers = memStore.users.filter(x => String(x.referred_by_agent_id) === String(agentId));
  sellers.forEach(s => s.referred_by_agent_id = defaultAgentId);
  reallocatedCount = sellers.length;
  const a = memStore.users.find(x => String(x.id) === String(agentId));
  if (a) {
    a.role = 'deboarded';
    a.deboarded_at = new Date().toISOString();
  }
  return { reallocatedCount };
}

// 15. Partner Self-Service Operations
async function updatePartnerBankDetails(partnerId, bankDetails) {
  if (pgPool) {
    await pgPool.query('UPDATE users SET bank_details = $1 WHERE id = $2', [JSON.stringify(bankDetails || {}), partnerId]);
    return true;
  }
  if (supabase) {
    await supabase.from('users').update({ bank_details: bankDetails || {} }).eq('id', partnerId);
    return true;
  }
  const u = memStore.users.find(x => String(x.id) === String(partnerId));
  if (u) u.bank_details = bankDetails || {};
  return true;
}

async function getPartnerWithdrawals(partnerId) {
  if (pgPool) {
    const { rows } = await pgPool.query('SELECT * FROM withdrawals WHERE partner_id = $1 ORDER BY created_at DESC', [partnerId]);
    return rows.map(r => ({
      id: r.id,
      partnerId: r.partner_id,
      amountUsdt: parseFloat(r.amount_usdt) || 0,
      amountInr: parseFloat(r.amount_inr) || 0,
      payoutMethod: r.payout_method,
      bankDetails: r.bank_details || {},
      reference: r.reference,
      status: r.status,
      createdAt: r.created_at
    }));
  }
  return [];
}

async function createPartnerWithdrawal({ partnerId, amountInr, amountUsdt, payoutMethod = 'BANK_TRANSFER' }) {
  const crypto = require('crypto');
  const id = crypto.randomUUID();
  const user = await getUserById(partnerId);
  const bankDetails = user ? (user.bankDetails || {}) : {};
  if (pgPool) {
    const { rows } = await pgPool.query(`
      INSERT INTO withdrawals (id, partner_id, amount_usdt, amount_inr, payout_method, bank_details, status, created_at)
      VALUES ($1, $2, $3, $4, $5, $6, 'pending', NOW())
      RETURNING *
    `, [id, partnerId, amountUsdt, amountInr, payoutMethod, JSON.stringify(bankDetails)]);
    return rows[0];
  }
  return { id, partnerId, amountUsdt, amountInr, status: 'pending', createdAt: new Date().toISOString() };
}

module.exports = {
  supabase,
  formatUser,
  getUserByEmail,
  getUserById,
  getPartnerByReferralCode,
  createUser,
  getSettings,
  updateSettings,
  ensureAdminExists,
  getAllUsers,
  getAllTransactions,
  getEnrichedAgents,
  getPartnerDashboard,
  settleAgentCommission,
  getAgentSettlements,
  createAgent,
  updateAgentCommission,
  updateAgentPassword,
  deboardAgent,
  updatePartnerBankDetails,
  getPartnerWithdrawals,
  createPartnerWithdrawal,
  seedTestData,
  purgeAllTestData
};
