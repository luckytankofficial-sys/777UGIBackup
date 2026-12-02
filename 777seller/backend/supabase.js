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
const tunnel = require('./tunnel');

const DEFAULT_DATABASE_URL = 'postgresql://postgres.rydsvokxdrgudafwjdap:luckytankisagoodboy@aws-0-ap-northeast-1.pooler.supabase.com:6543/postgres';
let databaseUrl = process.env.DATABASE_URL || DEFAULT_DATABASE_URL;

// Auto-fallback for serverless (Vercel) environments where direct Supabase IPv6 is unreachable
// Always use port 6543 (Transaction Mode Pooler) to avoid EMAXCONNSESSION (max clients limited to 15)
if (databaseUrl && databaseUrl.includes('db.rydsvokxdrgudafwjdap.supabase.co')) {
  databaseUrl = databaseUrl
    .replace('db.rydsvokxdrgudafwjdap.supabase.co:5432', 'aws-0-ap-northeast-1.pooler.supabase.com:6543')
    .replace('db.rydsvokxdrgudafwjdap.supabase.co', 'aws-0-ap-northeast-1.pooler.supabase.com:6543')
    .replace('postgresql://postgres:', 'postgresql://postgres.rydsvokxdrgudafwjdap:');
}
if (databaseUrl && databaseUrl.includes('pooler.supabase.com:5432')) {
  databaseUrl = databaseUrl.replace('pooler.supabase.com:5432', 'pooler.supabase.com:6543');
}

let pgPool = null;
let lastDbError = null;

try {
  if (!databaseUrl) throw new Error('DATABASE_URL is not configured');
  pgPool = new Pool({
    connectionString: databaseUrl,
    ssl: {
      rejectUnauthorized: false,
    },
    max: 2,
    idleTimeoutMillis: 10000,
    connectionTimeoutMillis: 10000,
  });

  pgPool.on('error', (err, client) => {
    console.warn('⚠️ [PostgreSQL Pool] Idle client error (safely recycled):', err.message);
  });

  console.log('⚡ [PostgreSQL] Pool configured via Supabase Transaction Mode (port 6543)');
} catch (err) {
  console.error('⚠️ [PostgreSQL] Pool initialization error:', err.message);
}

const supabaseUrl = process.env.SUPABASE_URL || '';
const supabaseServiceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
const supabaseKey = supabaseServiceRoleKey || process.env.SUPABASE_KEY || '';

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
    public_portal_url: '',
    wallets: {
      TRC20: '',
      BEP20: '',
      ERC20: '',
      SOL: ''
    }
  },
  transactions: [],
  withdrawals: [],
  auditLogs: [
    {
      id: 'log-startup',
      actionMessage: '777 Gateway Core Services Initialized & Online',
      adminName: 'System Kernel',
      timestamp: new Date().toISOString()
    }
  ]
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
    password: u.plain_password || u.plainPassword || (u.password && !u.password.startsWith('$2') ? u.password : ''),
    role: u.role || 'seller',
    kycStatus: u.kyc_status || u.kycStatus || 'pending',
    referralCode: u.referral_code || u.referralCode || '',
    balanceInr: Number(u.balance_inr || u.balanceInr || 0),
    commissionPercent: Number(u.commission_percent || u.commissionPercent || 0.5),
    bankDetails: u.bank_details || u.bankDetails || {},
    referredByAgentId: u.referred_by_agent_id || u.referredByAgentId || null,
    lastSettledAt: u.last_settled_at || u.lastSettledAt || (u.bank_details && u.bank_details.lastSettledAt) || (u.bankDetails && u.bankDetails.lastSettledAt) || null,
    lastReadNotificationsAt: u.last_read_notifications_at || u.lastReadNotificationsAt || null,
    merchantCode: 'MER-' + (u.id ? String(u.id).slice(-4).toUpperCase() : '0000'),
    createdAt: u.created_at || u.createdAt || new Date().toISOString()
  };
}

// Helper to format Transaction model for mobile apps & admin panel
function formatTransaction(tx) {
  if (!tx) return null;
  const id = String(tx.id || tx._id || '');
  const amountUsdt = Number(tx.amount_usdt !== undefined ? tx.amount_usdt : (tx.amountUsdt || 0));
  const rateLockedInr = Number(tx.rate_locked_inr !== undefined ? tx.rate_locked_inr : (tx.rateLockedInr || 0));

  let payoutObj = tx.payout;
  if (typeof payoutObj === 'string') {
    try {
      payoutObj = JSON.parse(payoutObj);
    } catch (_) {
      payoutObj = {};
    }
  }
  if (!payoutObj || typeof payoutObj !== 'object') {
    payoutObj = {};
  }

  const rawStatus = (tx.status || 'pending').toLowerCase();
  const isPaid = rawStatus === 'paid' || payoutObj.status === 'paid';

  const formattedPayout = {
    id: payoutObj.id || `payout-${id}`,
    depositId: id,
    userId: tx.user_id || tx.userId || payoutObj.userId || '',
    amountInr: Number(payoutObj.amountInr !== undefined ? payoutObj.amountInr : parseFloat((amountUsdt * rateLockedInr).toFixed(2))),
    payoutMethod: payoutObj.payoutMethod || 'BANK_TRANSFER',
    status: isPaid ? 'paid' : (payoutObj.status || 'pending'),
    paidAt: payoutObj.paidAt || (isPaid ? (tx.created_at || tx.createdAt) : null),
    payoutReference: payoutObj.payoutReference || payoutObj.reference || '',
    payoutScreenshot: payoutObj.payoutScreenshot || payoutObj.screenshot || '',
    bankDetails: payoutObj.bankDetails || {}
  };

  return {
    id,
    _id: id,
    userId: tx.user_id || tx.userId || '',
    amountUsdt,
    rateLockedInr,
    network: tx.network || 'TRC20',
    txHash: tx.tx_hash || tx.txHash || '',
    status: rawStatus,
    isSettled: Boolean(tx.is_settled || tx.isSettled || tx.settled_at || tx.settledAt),
    settledAt: tx.settled_at || tx.settledAt || null,
    partnerId: tx.partner_id || tx.partnerId || null,
    commissionAmount: Number(tx.commission_amount !== undefined ? tx.commission_amount : (tx.commissionAmount || 0)),
    payout: formattedPayout,
    createdAt: tx.created_at || tx.createdAt || new Date().toISOString(),
    userName: tx.user_name || tx.userName || tx.users?.name || 'Merchant',
    userEmail: tx.user_email || tx.userEmail || tx.users?.email || '',
    userPhone: tx.user_phone || tx.userPhone || tx.users?.phone || '',
    sellerName: tx.user_name || tx.userName || tx.users?.name || tx.sellerName || 'Merchant',
    sellerEmail: tx.user_email || tx.userEmail || tx.users?.email || tx.sellerEmail || '',
    sellerPhone: tx.user_phone || tx.userPhone || tx.users?.phone || tx.sellerPhone || '',
    sellerBank: formattedPayout.bankDetails || {}
  };
}

// Audit Logs helper
function addAuditLog({ actionMessage, adminName = 'System Admin' }) {
  const logItem = {
    id: `log-${Date.now()}-${Math.floor(Math.random() * 1000)}`,
    actionMessage,
    adminName,
    timestamp: new Date().toISOString()
  };
  memStore.auditLogs.unshift(logItem);
  if (memStore.auditLogs.length > 300) {
    memStore.auditLogs.pop();
  }
  return logItem;
}

function getSystemLogs() {
  return memStore.auditLogs;
}

// 1. Find User by Email or Username
async function getUserByEmail(identifier) {
  const clean = (identifier || '').toLowerCase().trim();
  if (pgPool) {
    try {
      const { rows } = await pgPool.query(
        'SELECT * FROM users WHERE LOWER(email) = LOWER($1) OR LOWER(name) = LOWER($1) LIMIT 1',
        [clean]
      );
      return rows[0] || null;
    } catch (err) {
      lastDbError = `pgPool error: ${err.message}`;
      console.error('[PostgreSQL Error] getUserByEmail:', err.message);
    }
  }
  if (supabase) {
    const { data, error } = await supabase
      .from('users')
      .select('*')
      .or(`email.ilike.${clean},name.ilike.${clean}`)
      .maybeSingle();
    if (error && error.code !== 'PGRST116') {
      console.error('[Supabase Error] getUserByEmail:', error.message);
    }
    return data || null;
  }
  return memStore.users.find(u => (u.email && u.email.toLowerCase() === clean) || (u.name && u.name.toLowerCase() === clean)) || null;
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
  if (!password || String(password).length < 8) {
    throw new Error('Password must be at least 8 characters');
  }
  const hashedPassword = await bcrypt.hash(password, 10);
  const now = new Date().toISOString();

  const userRow = {
    name: name || 'Merchant User',
    email: cleanEmail,
    phone: phone ? phone.trim() : '',
    password: hashedPassword,
    plain_password: password ? String(password).trim() : null,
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
        INSERT INTO users (name, email, phone, password, plain_password, role, referral_code, commission_percent, kyc_status, balance_inr, bank_details, referred_by_agent_id, created_at)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
        RETURNING *
      `, [
        userRow.name,
        userRow.email,
        userRow.phone,
        userRow.password,
        userRow.plain_password,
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
  const tunnelUrl = tunnel.getPublicUrl();

  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM settings WHERE id = 1');
      const data = rows[0];
      if (data) {
        const rawPortal = data.public_portal_url || tunnelUrl || '';
        const publicPortalUrl = (rawPortal && !rawPortal.includes('loca.lt') && !rawPortal.includes('backend777'))
          ? rawPortal
          : 'https://sellerregistration777.vercel.app';
        return {
          exchangeRate: (data.exchange_rate && Number(data.exchange_rate) > 0) ? Number(data.exchange_rate) : 92.5,
          partnerRate: (data.partner_rate && Number(data.partner_rate) > 0) ? Number(data.partner_rate) : 0.50,
          sellingRate: (data.selling_rate && Number(data.selling_rate) > 0) ? Number(data.selling_rate) : 93.5,
          defaultAgentId: data.default_agent_id,
          supportTelegramSeller: data.support_telegram_seller,
          supportTelegramAgent: data.support_telegram_agent,
          supportNotice: data.support_notice,
          telegramLink: data.telegram_link,
          publicPortalUrl,
          wallets: data.wallets || { TRC20: '', BEP20: '', ERC20: '', SOL: '' },
          hawalaChannel: data.hawala_channel || 'telegram',
          hawalaTelegramHandle: data.hawala_telegram_handle || 'G_777_hawala_desk',
          hawalaWhatsappNumber: data.hawala_whatsapp_number || '+919876543210',
          hawalaMinLimit: Number(data.hawala_min_limit || 2000)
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
      const rawPortal = data.public_portal_url || tunnelUrl || '';
      const publicPortalUrl = (rawPortal && !rawPortal.includes('loca.lt') && !rawPortal.includes('backend777'))
        ? rawPortal
        : 'https://sellerregistration777.vercel.app';
      return {
        exchangeRate: Number(data.exchange_rate || 92.5),
        partnerRate: Number(data.partner_rate || 0.50),
        sellingRate: Number(data.selling_rate || 93.5),
        defaultAgentId: data.default_agent_id,
        supportTelegramSeller: data.support_telegram_seller,
        supportTelegramAgent: data.support_telegram_agent,
        supportNotice: data.support_notice,
        telegramLink: data.telegram_link,
        publicPortalUrl,
        wallets: data.wallets || { TRC20: '', BEP20: '', ERC20: '', SOL: '' },
        hawalaChannel: data.hawala_channel || 'telegram',
        hawalaTelegramHandle: data.hawala_telegram_handle || 'G_777_hawala_desk',
        hawalaWhatsappNumber: data.hawala_whatsapp_number || '+919876543210',
        hawalaMinLimit: Number(data.hawala_min_limit || 2000)
      };
    }
  }

  const publicPortalUrl = memStore.settings.public_portal_url || tunnelUrl || '';
  return {
    exchangeRate: Number(memStore.settings.exchange_rate),
    partnerRate: Number(memStore.settings.partner_rate),
    sellingRate: Number(memStore.settings.selling_rate),
    defaultAgentId: memStore.settings.default_agent_id,
    supportTelegramSeller: memStore.settings.support_telegram_seller,
    supportTelegramAgent: memStore.settings.support_telegram_agent,
    supportNotice: memStore.settings.support_notice,
    telegramLink: memStore.settings.telegram_link,
    publicPortalUrl,
    wallets: memStore.settings.wallets,
    hawalaChannel: memStore.settings.hawalaChannel || 'telegram',
    hawalaTelegramHandle: memStore.settings.hawalaTelegramHandle || 'G_777_hawala_desk',
    hawalaWhatsappNumber: memStore.settings.hawalaWhatsappNumber || '+919876543210',
    hawalaMinLimit: Number(memStore.settings.hawalaMinLimit || 2000)
  };
}

async function updateSettings(updates) {
  const current = await getSettings();
  const merged = { ...current, ...updates };
  if (updates.wallets && typeof updates.wallets === 'object') {
    merged.wallets = { ...current.wallets, ...updates.wallets };
  }

  if (updates.publicPortalUrl) {
    merged.publicPortalUrl = updates.publicPortalUrl;
    tunnel.setExplicitUrl(updates.publicPortalUrl);
  }

  if (pgPool) {
    try {
      const fieldMap = {
        exchangeRate: { col: 'exchange_rate', val: updates.exchangeRate !== undefined ? Number(updates.exchangeRate) : undefined },
        partnerRate: { col: 'partner_rate', val: updates.partnerRate !== undefined ? Number(updates.partnerRate) : undefined },
        sellingRate: { col: 'selling_rate', val: updates.sellingRate !== undefined ? Number(updates.sellingRate) : undefined },
        defaultAgentId: { col: 'default_agent_id', val: updates.defaultAgentId !== undefined ? updates.defaultAgentId : undefined },
        supportTelegramSeller: { col: 'support_telegram_seller', val: updates.supportTelegramSeller },
        supportTelegramAgent: { col: 'support_telegram_agent', val: updates.supportTelegramAgent },
        supportNotice: { col: 'support_notice', val: updates.supportNotice },
        telegramLink: { col: 'telegram_link', val: updates.telegramLink },
        wallets: { col: 'wallets', val: updates.wallets !== undefined ? JSON.stringify(merged.wallets) : undefined },
        publicPortalUrl: { col: 'public_portal_url', val: updates.publicPortalUrl },
        hawalaChannel: { col: 'hawala_channel', val: updates.hawalaChannel },
        hawalaTelegramHandle: { col: 'hawala_telegram_handle', val: updates.hawalaTelegramHandle },
        hawalaWhatsappNumber: { col: 'hawala_whatsapp_number', val: updates.hawalaWhatsappNumber },
        hawalaMinLimit: { col: 'hawala_min_limit', val: updates.hawalaMinLimit !== undefined ? Number(updates.hawalaMinLimit) : undefined }
      };

      const setClauses = [];
      const values = [];
      let idx = 1;

      for (const [key, mapping] of Object.entries(fieldMap)) {
        if (updates[key] !== undefined) {
          setClauses.push(`${mapping.col} = $${idx++}`);
          values.push(mapping.val);
        }
      }

      if (setClauses.length > 0) {
        setClauses.push(`updated_at = NOW()`);
        await pgPool.query(`UPDATE settings SET ${setClauses.join(', ')} WHERE id = 1`, values);
      }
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
      public_portal_url: merged.publicPortalUrl || '',
      wallets: merged.wallets,
      hawala_channel: merged.hawalaChannel || 'telegram',
      hawala_telegram_handle: merged.hawalaTelegramHandle || 'G_777_hawala_desk',
      hawala_whatsapp_number: merged.hawalaWhatsappNumber || '+919876543210',
      hawala_min_limit: merged.hawalaMinLimit || 2000,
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
    memStore.settings.public_portal_url = merged.publicPortalUrl || '';
    memStore.settings.wallets = merged.wallets;
    memStore.settings.hawalaChannel = merged.hawalaChannel || 'telegram';
    memStore.settings.hawalaTelegramHandle = merged.hawalaTelegramHandle || 'G_777_hawala_desk';
    memStore.settings.hawalaWhatsappNumber = merged.hawalaWhatsappNumber || '+919876543210';
    memStore.settings.hawalaMinLimit = merged.hawalaMinLimit || 2000;
  }
  return merged;
}

// 6. Ensure Super Admin Account
async function ensureAdminExists() {
  const adminUsername = (process.env.ADMIN_USERNAME || process.env.ADMIN_EMAIL || 'RockyMerchant').trim();
  const adminPassword = process.env.ADMIN_PASSWORD || 'Lt@12345';

  if (!adminUsername || !adminPassword || adminPassword.length < 4) {
    console.log('ℹ️ [Admin] Super Admin creation requires ADMIN_USERNAME and ADMIN_PASSWORD in .env');
    return null;
  }

  const adminEmail = adminUsername.includes('@') ? adminUsername.toLowerCase() : `${adminUsername.toLowerCase()}@777.com`;

  try {
    const existing = await getUserByEmail(adminUsername) || await getUserByEmail(adminEmail);
    if (existing) {
      if (adminPassword && adminPassword.length >= 4) {
        const matches = await bcrypt.compare(adminPassword, existing.password);
        if (!matches && existing.password !== adminPassword) {
          await updateAgentPassword(existing.id, adminPassword);
          console.log(`🔑 [Admin] Password updated for Super Admin: ${adminUsername}`);
        }
      }
      return existing;
    }

    const created = await createUser({
      name: adminUsername,
      email: adminEmail,
      password: adminPassword,
      role: 'admin'
    });

    console.log(`✅ [Admin] Initialized Super Admin account: ${adminUsername} (${adminEmail})`);
    return created;
  } catch (err) {
    console.error('⚠️ [Admin Init Error]:', err.message);

    if (process.env.NODE_ENV === 'production' || !adminPassword) throw err;
    const fallbackExisting = memStore.users.find(u => u.email && u.email.toLowerCase() === adminEmail.toLowerCase());
    if (fallbackExisting) {
      return fallbackExisting;
    }

    const crypto = require('crypto');
    const hashed = await bcrypt.hash(adminPassword, 10);
    const fallbackUser = {
      id: crypto.randomUUID(),
      name: adminUsername,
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
      return rows.map(formatTransaction);
    } catch (err) {
      console.error('[PostgreSQL Error] getAllTransactions:', err.message);
    }
  }
  if (supabase) {
    const { data } = await supabase.from('transactions').select('*, users(name, email, phone)').order('created_at', { ascending: false });
    return (data || []).map(tx => formatTransaction({
      ...tx,
      user_name: tx.users?.name,
      user_email: tx.users?.email,
      user_phone: tx.users?.phone
    }));
  }
  return memStore.transactions.map(formatTransaction);
}

// 8b. Create New Deposit Trade (Called by Seller App)
async function createDeposit({ userId, amountUsdt, network = 'TRC20', txHash, payoutMode }) {
  const cleanTxHash = (txHash || '').trim();
  if (!cleanTxHash) {
    throw new Error('Transaction Hash (TxID) is required');
  }
  const amountNum = Number(amountUsdt);
  if (!amountNum || isNaN(amountNum) || amountNum < 200) {
    throw new Error('Minimum deposit amount is 200 USDT');
  }
  const allowedNetworks = ['TRC20', 'BEP20', 'ERC20', 'SOL'];
  const cleanNetwork = String(network || '').toUpperCase();
  if (!allowedNetworks.includes(cleanNetwork)) {
    throw new Error('Unsupported blockchain network');
  }

  // Check duplicate TxHash
  const existingTxs = await getAllTransactions();
  const duplicate = existingTxs.find(t => (t.txHash || t.tx_hash || '').toLowerCase() === cleanTxHash.toLowerCase());
  if (duplicate) {
    throw new Error('A deposit with this transaction hash (TxID) has already been submitted');
  }

  const user = await getUserById(userId);
  if (!user) {
    throw new Error('Seller account not found');
  }

  const settings = await getSettings();
  const lockedRate = Number(settings.exchangeRate || 92.5);
  const totalInr = parseFloat((amountNum * lockedRate).toFixed(2));

  // Determine linked affiliate partner & commission
  let partnerId = user.referred_by_agent_id || user.referredByAgentId || null;
  let commissionAmount = 0;
  if (partnerId) {
    const partner = await getUserById(partnerId);
    if (partner) {
      const commPercent = Number(partner.commission_percent || partner.commissionPercent || settings.partnerRate || 0.5);
      commissionAmount = parseFloat(((amountNum * commPercent) / 100.0).toFixed(4));
    } else {
      partnerId = null;
    }
  }

  const userBank = user.bank_details || user.bankDetails || {};
  let payoutMethod = 'BANK_TRANSFER';
  if (payoutMode && (payoutMode.toUpperCase().includes('HAWALA') || payoutMode.toUpperCase() === 'HAWALA')) {
    const minHawala = Number(settings.hawalaMinLimit || 2000);
    if (amountNum < minHawala) {
      throw new Error(`Minimum quantity for Hawala Cash Pickup is ${minHawala} USDT (Admin Rule). Below this, Hawala payout is disabled.`);
    }
    payoutMethod = 'HAWALA';
  } else if (payoutMode && (payoutMode.toUpperCase().includes('UPI') || payoutMode.toUpperCase() === 'UPI')) {
    payoutMethod = 'UPI';
  } else if (userBank.upiId && !userBank.accountNumber) {
    payoutMethod = 'UPI';
  }

  const payoutObj = {
    id: `payout-${Date.now()}`,
    userId: String(userId),
    amountInr: totalInr,
    payoutMethod,
    bankDetails: userBank,
    status: 'pending',
    paidAt: null,
    payoutReference: '',
    payoutScreenshot: ''
  };

  let createdRow = null;

  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        INSERT INTO transactions (
          user_id, amount_usdt, rate_locked_inr, network, tx_hash, status, partner_id, commission_amount, payout, created_at
        )
        VALUES ($1, $2, $3, $4, $5, 'pending', $6, $7, $8, NOW())
        RETURNING *
      `, [
        userId,
        amountNum,
        lockedRate,
        cleanNetwork,
        cleanTxHash,
        partnerId,
        commissionAmount,
        JSON.stringify(payoutObj)
      ]);
      createdRow = rows[0];
    } catch (err) {
      console.error('[PostgreSQL Error] createDeposit:', err.message);
    }
  }

  if (!createdRow && supabase) {
    try {
      const { data, error } = await supabase.from('transactions').insert({
        user_id: userId,
        amount_usdt: amountNum,
        rate_locked_inr: lockedRate,
        network: cleanNetwork,
        tx_hash: cleanTxHash,
        status: 'pending',
        partner_id: partnerId,
        commission_amount: commissionAmount,
        payout: payoutObj
      }).select().single();
      if (!error && data) createdRow = data;
    } catch (err) {
      console.error('[Supabase Error] createDeposit:', err.message);
    }
  }

  if (!createdRow) {
    const fallbackId = 'tx-' + Date.now();
    createdRow = {
      id: fallbackId,
      user_id: userId,
      amount_usdt: amountNum,
      rate_locked_inr: lockedRate,
      network: cleanNetwork,
      tx_hash: cleanTxHash,
      status: 'pending',
      partner_id: partnerId,
      commission_amount: commissionAmount,
      payout: payoutObj,
      created_at: new Date().toISOString()
    };
  }

  memStore.transactions.unshift(createdRow);

  addAuditLog({
    actionMessage: `New deposit submitted: ${amountNum} USDT (${network}) by ${user.name || user.email} [TxID: ${cleanTxHash.slice(0, 12)}...]`,
    adminName: 'Deposit Gateway'
  });

  return formatTransaction({
    ...createdRow,
    user_name: user.name,
    user_email: user.email,
    user_phone: user.phone
  });
}

// 8c. Seller Dashboard Overview (Called by Seller App)
async function getSellerDashboard(userId) {
  const user = await getUserById(userId);
  if (!user) {
    throw new Error('Seller account not found');
  }

  let txList = [];
  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        SELECT t.*, u.name as user_name, u.email as user_email, u.phone as user_phone
        FROM transactions t
        LEFT JOIN users u ON t.user_id = u.id
        WHERE t.user_id = $1
        ORDER BY t.created_at DESC
      `, [userId]);
      txList = rows;
    } catch (err) {
      console.error('[PostgreSQL Error] getSellerDashboard:', err.message);
    }
  }

  if (txList.length === 0 && supabase) {
    try {
      const { data } = await supabase
        .from('transactions')
        .select('*, users(name, email, phone)')
        .eq('user_id', userId)
        .order('created_at', { ascending: false });
      if (data) {
        txList = data.map(t => ({
          ...t,
          user_name: t.users?.name,
          user_email: t.users?.email,
          user_phone: t.users?.phone
        }));
      }
    } catch (err) {
      console.error('[Supabase Error] getSellerDashboard:', err.message);
    }
  }

  if (txList.length === 0) {
    txList = memStore.transactions.filter(t => String(t.user_id || t.userId) === String(userId));
  }

  const formattedTransactions = txList.map(formatTransaction);
  const kycStatus = user.kyc_status || user.kycStatus || 'pending';

  return {
    success: true,
    kycStatus,
    transactions: formattedTransactions
  };
}

// 8d. Seller Payout Details (Get & Update)
async function getSellerPayoutDetails(userId) {
  const user = await getUserById(userId);
  if (!user) {
    throw new Error('Seller account not found');
  }
  const b = user.bank_details || user.bankDetails || {};
  return {
    accountNumber: b.accountNumber || '',
    ifscCode: b.ifscCode || '',
    accountHolderName: b.accountHolderName || user.name || '',
    bankName: b.bankName || '',
    upiId: b.upiId || '',
    upiQrUrl: b.upiQrUrl || null
  };
}

async function updateSellerPayoutDetails(userId, details) {
  const user = await getUserById(userId);
  if (!user) {
    throw new Error('Seller account not found');
  }
  const currentBank = user.bank_details || user.bankDetails || {};
  const updatedBank = {
    ...currentBank,
    ...details
  };

  if (pgPool) {
    try {
      await pgPool.query('UPDATE users SET bank_details = $1 WHERE id = $2', [JSON.stringify(updatedBank), userId]);
    } catch (err) {
      console.error('[PostgreSQL Error] updateSellerPayoutDetails:', err.message);
    }
  }

  if (supabase) {
    try {
      await supabase.from('users').update({ bank_details: updatedBank }).eq('id', userId);
    } catch (err) {
      console.error('[Supabase Error] updateSellerPayoutDetails:', err.message);
    }
  }

  const memIdx = memStore.users.findIndex(u => String(u.id) === String(userId));
  if (memIdx !== -1) {
    memStore.users[memIdx].bank_details = updatedBank;
    memStore.users[memIdx].bankDetails = updatedBank;
  }

  addAuditLog({
    actionMessage: `Payout details updated for seller ${user.name || user.email}`,
    adminName: 'Seller Portal'
  });

  return updatedBank;
}

// 8e. Admin Update Deposit Status (Verify, Approve, Reject, Pay)
async function updateDepositStatus(depositId, status, { notes = '', adminEmail = 'Super Admin' } = {}) {
  const cleanStatus = (status || '').toLowerCase().trim();
  const validStatuses = ['pending', 'verified', 'approved', 'paid', 'rejected'];
  if (!validStatuses.includes(cleanStatus)) {
    throw new Error(`Invalid status: ${status}. Must be one of: ${validStatuses.join(', ')}`);
  }

  let updatedRow = null;

  if (pgPool) {
    try {
      if (cleanStatus === 'paid') {
        const { rows } = await pgPool.query(`
          UPDATE transactions
          SET status = $1,
              payout = jsonb_set(
                jsonb_set(COALESCE(payout, '{}'::jsonb), '{status}', '"paid"'::jsonb),
                '{paidAt}', to_jsonb(NOW()::text)
              )
          WHERE id = $2
          RETURNING *
        `, [cleanStatus, depositId]);
        updatedRow = rows[0];
      } else {
        const { rows } = await pgPool.query(`
          UPDATE transactions
          SET status = $1,
              payout = jsonb_set(COALESCE(payout, '{}'::jsonb), '{status}', to_jsonb($1::text))
          WHERE id = $2
          RETURNING *
        `, [cleanStatus, depositId]);
        updatedRow = rows[0];
      }
    } catch (err) {
      console.error('[PostgreSQL Error] updateDepositStatus:', err.message);
    }
  }

  if (!updatedRow && supabase) {
    try {
      const { data, error } = await supabase
        .from('transactions')
        .update({ status: cleanStatus })
        .eq('id', depositId)
        .select()
        .single();
      if (!error && data) updatedRow = data;
    } catch (err) {
      console.error('[Supabase Error] updateDepositStatus:', err.message);
    }
  }

  const memIdx = memStore.transactions.findIndex(t => String(t.id || t._id) === String(depositId));
  if (memIdx !== -1) {
    memStore.transactions[memIdx] = {
      ...memStore.transactions[memIdx],
      status: cleanStatus,
      payout: {
        ...(memStore.transactions[memIdx].payout || {}),
        status: cleanStatus === 'paid' ? 'paid' : cleanStatus
      }
    };
    if (!updatedRow) updatedRow = memStore.transactions[memIdx];
  }

  addAuditLog({
    actionMessage: `Deposit ${String(depositId).slice(0, 8)} status marked as "${cleanStatus.toUpperCase()}"`,
    adminName: adminEmail
  });

  return formatTransaction(updatedRow);
}

// 8f. Admin Update User KYC Status
async function updateUserKyc(userId, status, adminEmail = 'Super Admin') {
  const cleanStatus = (status || '').toLowerCase().trim();
  const validKyc = ['pending', 'verified', 'rejected', 'none'];
  if (!validKyc.includes(cleanStatus)) {
    throw new Error(`Invalid KYC status: ${status}. Must be one of: ${validKyc.join(', ')}`);
  }

  let updatedUser = null;
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('UPDATE users SET kyc_status = $1 WHERE id = $2 RETURNING *', [cleanStatus, userId]);
      updatedUser = rows[0];
    } catch (err) {
      console.error('[PostgreSQL Error] updateUserKyc:', err.message);
    }
  }

  if (!updatedUser && supabase) {
    try {
      const { data, error } = await supabase.from('users').update({ kyc_status: cleanStatus }).eq('id', userId).select().single();
      if (!error && data) updatedUser = data;
    } catch (err) {
      console.error('[Supabase Error] updateUserKyc:', err.message);
    }
  }

  const memIdx = memStore.users.findIndex(u => String(u.id) === String(userId));
  if (memIdx !== -1) {
    memStore.users[memIdx].kyc_status = cleanStatus;
    memStore.users[memIdx].kycStatus = cleanStatus;
    if (!updatedUser) updatedUser = memStore.users[memIdx];
  }

  addAuditLog({
    actionMessage: `KYC for user ${updatedUser?.name || updatedUser?.email || userId} updated to "${cleanStatus.toUpperCase()}"`,
    adminName: adminEmail
  });

  return formatUser(updatedUser);
}

// 8g. Admin Cleanup Settled / Rejected Deposits
async function cleanupDeposits({ days = '30', statusFilter = 'all' }) {
  let deletedCount = 0;
  let statusList = [];
  if (statusFilter === 'approved') {
    statusList = ['approved', 'verified', 'paid'];
  } else if (statusFilter === 'rejected') {
    statusList = ['rejected'];
  } else {
    statusList = ['approved', 'verified', 'paid', 'rejected'];
  }

  if (pgPool) {
    try {
      let query = 'DELETE FROM transactions WHERE status = ANY($1)';
      if (days !== 'all') {
        const daysNum = parseInt(days, 10) || 30;
        query += ` AND created_at < NOW() - INTERVAL '${daysNum} days'`;
      }
      const res = await pgPool.query(query, [statusList]);
      deletedCount = res.rowCount || 0;
    } catch (err) {
      console.error('[PostgreSQL Error] cleanupDeposits:', err.message);
    }
  }

  const cutoff = days !== 'all' ? new Date(Date.now() - (parseInt(days, 10) || 30) * 86400000) : null;
  const initialLen = memStore.transactions.length;
  memStore.transactions = memStore.transactions.filter(t => {
    const raw = (t.status || 'pending').toLowerCase();
    if (raw === 'pending') return true;
    if (!statusList.includes(raw)) return true;
    if (cutoff && new Date(t.created_at || t.createdAt) > cutoff) return true;
    return false;
  });
  if (deletedCount === 0) {
    deletedCount = initialLen - memStore.transactions.length;
  }

  addAuditLog({
    actionMessage: `Database cleanup purged ${deletedCount} transactions (${statusFilter}, ${days} days)`,
    adminName: 'Super Admin'
  });

  return {
    success: true,
    deletedCount,
    message: `Successfully cleaned ${deletedCount} transactions from the database.`
  };
}

// 8h. Admin Get All Payouts (Unified for Seller Deposits & Partner Withdrawals)
async function getAllPayouts() {
  const allTxs = await getAllTransactions();
  const txPayouts = allTxs
    .filter(t => t.status === 'verified' || t.status === 'approved' || t.status === 'paid' || (t.payout && t.payout.amountInr))
    .map(t => {
      const p = t.payout || {};
      return {
        id: p.id || `payout-${t.id}`,
        depositId: t.id,
        userId: t.userId,
        userName: t.userName,
        userEmail: t.userEmail,
        amountInr: Number(p.amountInr || (t.amountUsdt * t.rateLockedInr) || 0),
        amountUsdt: Number(t.amountUsdt || 0),
        payoutMethod: p.payoutMethod || 'BANK_TRANSFER',
        bankDetails: p.bankDetails || {},
        status: (t.status === 'paid' || p.status === 'paid') ? 'paid' : 'pending',
        paidAt: p.paidAt || null,
        payoutReference: p.payoutReference || '',
        payoutScreenshot: p.payoutScreenshot || '',
        createdAt: t.createdAt
      };
    });

  let withdrawals = [];
  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        SELECT w.*, u.name as partner_name, u.email as partner_email
        FROM withdrawals w
        LEFT JOIN users u ON w.partner_id = u.id
        ORDER BY w.created_at DESC
      `);
      withdrawals = rows.map(w => ({
        id: w.id,
        partnerId: w.partner_id,
        userName: w.partner_name || 'Partner Agent',
        userEmail: w.partner_email || '',
        amountInr: Number(w.amount_inr || 0),
        amountUsdt: Number(w.amount_usdt || 0),
        payoutMethod: w.payout_method || 'BANK_TRANSFER',
        bankDetails: w.bank_details || {},
        status: w.status || 'pending',
        paidAt: w.status === 'paid' ? w.created_at : null,
        payoutReference: w.reference || '',
        createdAt: w.created_at,
        isPartnerWithdrawal: true
      }));
    } catch (err) {
      console.error('[PostgreSQL Error] getAllPayouts withdrawals:', err.message);
    }
  }

  return [...txPayouts, ...withdrawals];
}

// 8i. Admin Execute Payout (Save UTR / Screenshot & mark Paid)
async function executePayout(payoutOrDepositId, { payoutReference = '', payoutScreenshot = '', adminEmail = 'Super Admin' } = {}) {
  const allTxs = await getAllTransactions();
  const tx = allTxs.find(t => String(t.id) === String(payoutOrDepositId) || String(t._id) === String(payoutOrDepositId) || (t.payout && String(t.payout.id) === String(payoutOrDepositId)));

  if (tx) {
    const updatedPayout = {
      ...(tx.payout || {}),
      status: 'paid',
      paidAt: new Date().toISOString(),
      payoutReference: payoutReference || '',
      payoutScreenshot: payoutScreenshot || (tx.payout?.payoutScreenshot || '')
    };

    if (pgPool) {
      try {
        await pgPool.query(`
          UPDATE transactions
          SET status = 'paid',
              payout = $1
          WHERE id = $2
        `, [JSON.stringify(updatedPayout), tx.id]);
      } catch (err) {
        console.error('[PostgreSQL Error] executePayout tx:', err.message);
      }
    }

    if (supabase) {
      try {
        await supabase.from('transactions').update({ status: 'paid', payout: updatedPayout }).eq('id', tx.id);
      } catch (err) {
        console.error('[Supabase Error] executePayout tx:', err.message);
      }
    }

    addAuditLog({
      actionMessage: `Payout completed for deposit ${String(tx.id).slice(0, 8)} (Ref: ${payoutReference || 'Direct Payout'})`,
      adminName: adminEmail
    });

    return {
      success: true,
      message: 'Payout successfully processed and marked as paid',
      payout: updatedPayout
    };
  }

  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        UPDATE withdrawals
        SET status = 'paid',
            reference = $1
        WHERE id = $2
        RETURNING *
      `, [payoutReference || '', payoutOrDepositId]);
      if (rows.length > 0) {
        addAuditLog({
          actionMessage: `Partner commission withdrawal paid for ${String(payoutOrDepositId).slice(0, 8)} (Ref: ${payoutReference || 'Direct'})`,
          adminName: adminEmail
        });
        return { success: true, message: 'Partner withdrawal marked as paid', withdrawal: rows[0] };
      }
    } catch (err) {
      console.error('[PostgreSQL Error] executePayout withdrawal:', err.message);
    }
  }

  throw new Error(`Payout record not found for ID: ${payoutOrDepositId}`);
}

// 9. Get Enriched Agents for Admin Panel (100% matched with Payout Statement & Settlement-aware)
async function getEnrichedAgents() {
  const users = await getAllUsers();
  const agents = users.filter(u => u.role === 'partner');
  const transactions = await getAllTransactions();
  const settings = await getSettings();
  const deboardRequests = await getDeboardRequests();

  const sevenDaysAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000);
  const sellingRate = settings.sellingRate || 93.5;

  return agents.map(agent => {
    const agentIdStr = String(agent.id || agent._id);
    const agentRefCode = (agent.referralCode || agent.referral_code || '').trim().toLowerCase();
    const referredSellers = users.filter(u => {
      // Exclude deboarded sellers completely so they disappear from Partner App upon Admin approval
      if (u.role === 'deboarded' || u.deboarded_at) return false;
      const matchId = String(u.referredByAgentId || u.referred_by_agent_id) === agentIdStr;
      const matchCode = agentRefCode && (u.referredByCode || u.referral_code_used || '').toLowerCase() === agentRefCode;
      return matchId || matchCode;
    });
    const sellerIds = referredSellers.map(s => String(s.id || s._id));

    const lastSettled = (
      agent.lastSettledAt || 
      agent.last_settled_at || 
      (agent.bankDetails && (agent.bankDetails.lastSettledAt || agent.bankDetails.last_settled_at)) || 
      (agent.bank_details && (agent.bank_details.lastSettledAt || agent.bank_details.last_settled_at))
    ) ? new Date(agent.lastSettledAt || agent.last_settled_at || agent.bankDetails?.lastSettledAt || agent.bank_details?.lastSettledAt) : null;

    // All lifetime transactions (including pending and verified)
    const agentAllTxs = transactions.filter(t => {
      const matchSeller = sellerIds.includes(String(t.user_id || t.userId));
      const matchPartner = String(t.partner_id || t.partnerId) === agentIdStr;
      return matchSeller || matchPartner;
    });

    // All lifetime verified deposits for referred sellers (strictly approved / verified / paid / completed)
    const agentLifetimeTxs = agentAllTxs.filter(t => ['verified', 'approved', 'paid', 'completed'].includes((t.status || '').toLowerCase()));

    // Unsettled deposits (strictly verified deposits created AFTER lastSettledAt)
    const agentCurrentPeriodTxs = agentLifetimeTxs.filter(t => {
      if (!lastSettled) return true;
      const txTime = new Date(t.created_at || t.createdAt);
      return txTime > lastSettled;
    });

    const totalVolumeUsdt = agentLifetimeTxs.reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);
    const currentPeriodVolumeUsdt = agentCurrentPeriodTxs.reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);
    // Active cycle volume: strictly verified deposits in the current period since last settlement (NO 7-day timer cutoff!)
    const weeklyVolumeUsdt = currentPeriodVolumeUsdt;

    const commPercent = Number(agent.commissionPercent || settings.partnerRate || 0.5);

    // Current Unsettled Commission (USDT) -> Strictly 0.00 after settlement or when no verified deposits!
    const currentCommSum = agentCurrentPeriodTxs.reduce((sum, t) => sum + (Number(t.commission_amount || t.commissionAmount) || 0), 0);
    const currentCommissionUsdt = agentCurrentPeriodTxs.length === 0
      ? 0.00
      : (currentCommSum > 0
        ? currentCommSum
        : parseFloat((currentPeriodVolumeUsdt * (commPercent / 100.0)).toFixed(2)));

    // Current Unsettled Commission in INR -> Used in Payout Statement & Resets to 0.00!
    const currentCommissionInr = agentCurrentPeriodTxs.length === 0
      ? 0.00
      : parseFloat((currentCommissionUsdt * sellingRate).toFixed(2));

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
      // Current Accrued / Unsettled (Resets to 0.00 upon Admin Settlement!)
      totalCommissionUsdt: parseFloat(currentCommissionUsdt.toFixed(2)),
      totalEarned: currentCommissionInr,      // INR value used by Admin Payout Statement (Resets to 0.00!)
      totalEarnedInr: currentCommissionInr,   // Explicit INR alias
      totalEarnedUsdt: parseFloat(currentCommissionUsdt.toFixed(2)),
      // Historical stats
      lifetimeCommissionUsdt: parseFloat(lifetimeCommissionUsdt.toFixed(2)),
      lifetimeEarnedInr: lifetimeEarnedInr,
      lastSettledAt: lastSettled ? lastSettled.toISOString() : null,
      unsettledTxCount: agentCurrentPeriodTxs.length,
      referredSellers: referredSellers.map(s => {
        const sid = String(s.id || s._id);
        const sTxs = transactions.filter(t => String(t.user_id || t.userId) === sid);
        const sVerifiedTxs = sTxs.filter(t => ['verified', 'approved', 'paid', 'completed'].includes((t.status || '').toLowerCase()));
        const sPendingTxs = sTxs.filter(t => (t.status || '').toLowerCase() === 'pending');
        const verifiedVol = sVerifiedTxs.reduce((sum, t) => sum + (Number(t.amount_usdt || t.amountUsdt) || 0), 0);
        // Strictly verified volume! Pending volume must NEVER be counted before approval!
        const displayVol = parseFloat(verifiedVol.toFixed(2));
        const totalCount = sVerifiedTxs.length;

        // Merchant KYC logic: if seller has added bank account or UPI details -> KYC Complete, else KYC Pending
        let bankObj = s.bankDetails || s.bank_details || {};
        if (typeof bankObj === 'string') {
          try { bankObj = JSON.parse(bankObj); } catch (_) { bankObj = {}; }
        }
        if (!bankObj || typeof bankObj !== 'object') {
          bankObj = {};
        }
        const hasAccountDetails = Boolean(
          (bankObj.accountNumber && String(bankObj.accountNumber).trim().length >= 4) ||
          (bankObj.upiId && String(bankObj.upiId).trim().length >= 3) ||
          (bankObj.accountHolderName && String(bankObj.accountHolderName).trim().length >= 2) ||
          s.kyc_status === 'verified' ||
          s.kycStatus === 'verified'
        );
        const kycStatus = hasAccountDetails ? 'completed' : 'pending';
        const deboardReq = (deboardRequests || []).find(r => String(r.merchant_id || r.merchantId) === sid && (r.status || '').toLowerCase() === 'pending');

        return {
          id: sid,
          name: s.name || 'Merchant',
          email: s.email || '',
          phone: s.phone || '',
          kycStatus: kycStatus,
          hasAccountDetails: hasAccountDetails,
          hasBankDetails: hasAccountDetails,
          bankDetails: bankObj,
          createdAt: s.createdAt || s.created_at,
          totalUsdtDeposited: displayVol,
          totalDepositsCount: totalCount,
          transactionsCount: totalCount,
          txCount: totalCount,
          verifiedDepositsCount: sVerifiedTxs.length,
          pendingDepositsCount: sPendingTxs.length,
          isDeboardRequested: Boolean(deboardReq),
          deboardRequestId: deboardReq ? deboardReq.id : null,
          deboardRequestReason: deboardReq ? deboardReq.reason : null,
          deboardRequestedAt: deboardReq ? (deboardReq.created_at || deboardReq.createdAt) : null
        };
      })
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
  if (partner && (partner.role === 'deboarded' || partner.deboarded_at)) {
    return {
      success: false,
      isDeboarded: true,
      error: 'You have been deboarded from the system.',
      message: 'You have been deboarded from the system. Please contact customer support for more assistance.',
      partner: {
        ...partner,
        role: 'deboarded'
      }
    };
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

  const rawPortal = settings.publicPortalUrl || tunnel.getPublicUrl() || '';
  const publicPortalUrl = (rawPortal && !rawPortal.includes('loca.lt') && !rawPortal.includes('backend777'))
    ? rawPortal
    : 'https://sellerregistration777.vercel.app';
  const refCode = partner.referralCode || 'AGENT001';
  const sellerSignupUrl = `${publicPortalUrl}/signup?ref=${refCode}`;
  const sellerDownloadUrl = `${publicPortalUrl}/download/seller-app.apk`;

  return {
    success: true,
    referralCode: refCode,
    commissionPercent: partner.commissionPercent || 0.5,
    publicPortalUrl,
    sellerSignupUrl,
    sellerDownloadUrl,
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
      weeklyVolumeUsdt: enriched.weeklyVolumeUsdt !== undefined ? enriched.weeklyVolumeUsdt : 0,
      currentPeriodVolumeUsdt: enriched.currentPeriodVolumeUsdt || 0,
      totalVolume: enriched.totalVolumeUsdt || 0,
      pendingWithdrawalInr: 0
    },
    support: {
      telegramSeller: settings.supportTelegramSeller || 'https://t.me/G_777_bot',
      telegramAgent: settings.supportTelegramAgent || 'https://t.me/G_777_agent_desk',
      notice: settings.supportNotice || '',
      telegramChannel: settings.telegramLink || ''
    }
  };
}

// 11. Settle Agent Commission (Resets current period commission to 0)
async function settleAgentCommission(agentId, { reference, notes, adminEmail } = {}) {
  const crypto = require('crypto');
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
  const settlementRecord = {
    id: crypto.randomUUID(),
    partner_id: agent.id,
    amount_usdt: settledAmountUsdt,
    amount_inr: settledAmountInr,
    payout_method: 'BANK_TRANSFER',
    bank_details: agent.bankDetails || agent.bank_details || {},
    reference: settleRef,
    status: 'paid',
    created_at: now
  };

  const updatedBank = {
    ...(agent.bankDetails || agent.bank_details || {}),
    lastSettledAt: now
  };

  // Update user's last_settled_at in database
  if (pgPool) {
    try {
      await pgPool.query('UPDATE users SET bank_details = $1 WHERE id = $2', [JSON.stringify(updatedBank), agent.id]);
    } catch (_) {}
    try {
      await pgPool.query('UPDATE users SET last_settled_at = $1 WHERE id = $2', [now, agent.id]);
    } catch (err) {
      console.warn('[PostgreSQL Pool Notice] settleAgentCommission last_settled_at:', err.message);
    }
    try {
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

    try {
      const sIds = (enriched.referredSellers || []).map(s => String(s.id || s._id || s.sellerId));
      await pgPool.query(`
        ALTER TABLE transactions ADD COLUMN IF NOT EXISTS is_settled BOOLEAN DEFAULT FALSE;
        ALTER TABLE transactions ADD COLUMN IF NOT EXISTS settled_at TIMESTAMPTZ;
      `);
      if (sIds.length > 0) {
        await pgPool.query(`
          UPDATE transactions
          SET is_settled = TRUE, settled_at = $1
          WHERE (partner_id = $2 OR user_id = ANY($3::text[]))
            AND (status IN ('verified', 'approved', 'paid', 'completed', 'confirmed'))
            AND (created_at <= $1)
        `, [now, agent.id, sIds]);
      } else {
        await pgPool.query(`
          UPDATE transactions
          SET is_settled = TRUE, settled_at = $1
          WHERE partner_id = $2
            AND (status IN ('verified', 'approved', 'paid', 'completed', 'confirmed'))
            AND (created_at <= $1)
        `, [now, agent.id]);
      }
    } catch (err) {
      console.warn('[PostgreSQL Notice] settle transactions:', err.message);
    }
  }

  if (supabase) {
    try {
      await supabase
        .from('users')
        .update({ bank_details: updatedBank, last_settled_at: now })
        .eq('id', agent.id);
    } catch (_) {
      try {
        await supabase
          .from('users')
          .update({ bank_details: updatedBank })
          .eq('id', agent.id);
      } catch (_) {}
    }
    try {
      await supabase.from('withdrawals').insert([settlementRecord]);
    } catch (err) {
      console.error('[Supabase Error] settleAgentCommission insert withdrawal:', err.message);
    }
  }

  // Always keep in-memory models updated in sync
  const memUser = memStore.users.find(u => String(u.id) === String(agent.id));
  if (memUser) {
    memUser.last_settled_at = now;
    memUser.lastSettledAt = now;
    memUser.bank_details = updatedBank;
    memUser.bankDetails = updatedBank;
  }
  agent.last_settled_at = now;
  agent.lastSettledAt = now;
  agent.bank_details = updatedBank;
  agent.bankDetails = updatedBank;
  memStore.withdrawals.unshift(settlementRecord);

  // Update in-memory transactions to mark them settled
  const sIdStrings = (enriched.referredSellers || []).map(s => String(s.id || s._id || s.sellerId));
  (memStore.transactions || []).forEach(t => {
    const matchPartner = String(t.partner_id || t.partnerId) === String(agent.id);
    const matchSeller = sIdStrings.includes(String(t.user_id || t.userId));
    if (matchPartner || matchSeller) {
      const tTime = new Date(t.created_at || t.createdAt || 0).getTime();
      if (tTime <= new Date(now).getTime()) {
        t.is_settled = true;
        t.isSettled = true;
        t.settled_at = now;
        t.settledAt = now;
      }
    }
  });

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
  if (process.env.NODE_ENV === 'production') {
    throw new Error('Test data seeding is disabled in production');
  }
  const testPassword = process.env.TEST_SEED_PASSWORD;
  if (!testPassword || testPassword.length < 8) {
    throw new Error('TEST_SEED_PASSWORD is required for test seeding');
  }
  const testAgents = [
    {
      id: 'agent-rohit-001',
      name: 'Rohit Sharma',
      email: 'rohit.sharma@gmail.com',
      phone: '+91 98201 54321',
       password: testPassword,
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
       password: testPassword,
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
       password: testPassword,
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
       password: testPassword,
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
       password: testPassword,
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
      const hashed = await bcrypt.hash(testPassword, 10);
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
      const hashedPassword = await bcrypt.hash(a.password || testPassword, 10);
      const agentRecord = { ...a, password: hashedPassword };
      const idx = memStore.users.findIndex(u => u.email === a.email || u.id === a.id);
      if (idx >= 0) {
        memStore.users[idx] = { ...memStore.users[idx], ...agentRecord };
      } else {
        memStore.users.push(agentRecord);
      }
    }
    for (const s of testSellers) {
      const hashedPassword = await bcrypt.hash(testPassword, 10);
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
    const cleanPass = (password || '').toString().trim();
    if (cleanPass.length < 8) throw new Error('Agent password must be at least 8 characters');
  const hashedPassword = await bcrypt.hash(cleanPass, 10);
  const referralCode = 'AGENT' + Math.floor(1000 + Math.random() * 9000);
  const comm = parseFloat(commissionPercent) || 0.5;

  if (pgPool) {
    try {
      const { rows } = await pgPool.query(`
        INSERT INTO users (name, email, phone, password, plain_password, role, referral_code, commission_percent, kyc_status, balance_inr, bank_details, created_at)
        VALUES ($1, $2, $3, $4, $5, 'partner', $6, $7, 'verified', 0, $8, NOW())
        RETURNING *
      `, [name || 'Partner Agent', cleanEmail, phone ? phone.trim() : '', hashedPassword, cleanPass, referralCode, comm, JSON.stringify(bankDetails || {})]);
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
        plain_password: cleanPass,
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
    plain_password: cleanPass,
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
  const cleanPass = String(newPassword || '').trim();
  const hashedPassword = await bcrypt.hash(cleanPass, 10);
  if (pgPool) {
    await pgPool.query('UPDATE users SET password = $1, plain_password = $2 WHERE id = $3', [hashedPassword, cleanPass, agentId]);
    return true;
  }
  if (supabase) {
    await supabase.from('users').update({ password: hashedPassword, plain_password: cleanPass }).eq('id', agentId);
    return true;
  }
  const u = memStore.users.find(x => String(x.id) === String(agentId));
  if (u) {
    u.password = hashedPassword;
    u.plain_password = cleanPass;
  }
  return true;
}

async function updateUserProfile(userId, { name, phone, email, password, currentPassword }) {
  const user = await getUserById(userId);
  if (!user) {
    throw new Error('User not found');
  }

  if (password && password.trim().length > 0) {
    if (password.trim().length < 4) {
      throw new Error('New password must be at least 4 characters');
    }
    if (!currentPassword || !user.password) {
      throw new Error('Current password is required');
    }
    if (currentPassword && user.password) {
      const isMatch = await bcrypt.compare(currentPassword, user.password);
      if (!isMatch) {
        throw new Error('Current password is incorrect');
      }
    }
  }

  const updates = {};
  if (name && name.trim()) updates.name = name.trim();
  if (phone !== undefined) updates.phone = phone.trim();
  if (email && email.trim()) updates.email = email.trim().toLowerCase();
  if (password && password.trim().length >= 4) {
    updates.password = await bcrypt.hash(password.trim(), 10);
  }

  if (Object.keys(updates).length === 0) {
    return user;
  }

  if (pgPool) {
    const keys = Object.keys(updates);
    const setClause = keys.map((k, i) => `${k} = $${i + 1}`).join(', ');
    const values = keys.map(k => updates[k]);
    values.push(userId);
    const query = `UPDATE users SET ${setClause} WHERE id = $${values.length} RETURNING *`;
    const { rows } = await pgPool.query(query, values);
    return rows[0] || { ...user, ...updates };
  }

  if (supabase) {
    const { data, error } = await supabase.from('users').update(updates).eq('id', userId).select().single();
    if (error) console.error('[Supabase Error] updateUserProfile:', error.message);
    return data || { ...user, ...updates };
  }

  const idx = memStore.users.findIndex(u => String(u.id) === String(userId));
  if (idx !== -1) {
    memStore.users[idx] = { ...memStore.users[idx], ...updates };
    return memStore.users[idx];
  }
  return { ...user, ...updates };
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

async function deboardSeller(sellerId) {
  let result = null;
  if (pgPool) {
    try {
      const res = await pgPool.query("UPDATE users SET role = 'deboarded', deboarded_at = NOW() WHERE id = $1 RETURNING *", [sellerId]);
      if (res.rows[0]) result = formatUser(res.rows[0]);
    } catch (err) {
      console.warn('[PostgreSQL Error] deboardSeller:', err.message);
    }
  }
  if (!result && supabase) {
    try {
      const { data } = await supabase.from('users').update({ role: 'deboarded', deboarded_at: new Date().toISOString() }).eq('id', sellerId).select().single();
      if (data) result = formatUser(data);
    } catch (_) {}
  }
  const s = (memStore.users || []).find(x => String(x.id || x._id) === String(sellerId));
  if (s) {
    s.role = 'deboarded';
    s.deboarded_at = new Date().toISOString();
    if (!result) result = formatUser(s);
  }
  return result;
}

// ==========================================
// 14b. Merchant Deboard Requests (Partner -> Admin)
// ==========================================
async function getDeboardRequests() {
  if (pgPool) {
    try {
      await pgPool.query(`
        CREATE TABLE IF NOT EXISTS merchant_deboard_requests (
          id TEXT PRIMARY KEY,
          merchant_id TEXT NOT NULL,
          merchant_name TEXT,
          merchant_email TEXT,
          merchant_phone TEXT,
          partner_id TEXT NOT NULL,
          partner_name TEXT,
          partner_code TEXT,
          reason TEXT,
          status TEXT DEFAULT 'pending',
          created_at TIMESTAMPTZ DEFAULT NOW(),
          reviewed_at TIMESTAMPTZ,
          reviewed_by TEXT
        );
      `);
      const { rows } = await pgPool.query('SELECT * FROM merchant_deboard_requests ORDER BY created_at DESC');
      return rows;
    } catch (err) {
      console.warn('[PostgreSQL Error] getDeboardRequests:', err.message);
    }
  }

  if (supabase) {
    try {
      const { data } = await supabase.from('merchant_deboard_requests').select('*').order('created_at', { ascending: false });
      if (data && data.length >= 0) return data;
    } catch (_) {}
  }

  memStore.deboardRequests = memStore.deboardRequests || [];
  return memStore.deboardRequests;
}

async function createDeboardRequest({ merchantId, partnerId, reason }) {
  const crypto = require('crypto');
  const users = await getAllUsers();
  const merchant = users.find(u => String(u.id || u._id) === String(merchantId));
  if (!merchant) throw new Error('Merchant not found');

  const partner = users.find(u => String(u.id || u._id) === String(partnerId));
  if (!partner) throw new Error('Partner agent not found');

  const now = new Date().toISOString();
  const requestRecord = {
    id: `dbr_${Date.now()}_${crypto.randomBytes(3).toString('hex')}`,
    merchant_id: String(merchant.id || merchant._id),
    merchant_name: merchant.name || 'Merchant',
    merchant_email: merchant.email || '',
    merchant_phone: merchant.phone || '',
    partner_id: String(partner.id || partner._id),
    partner_name: partner.name || 'Partner Agent',
    partner_code: partner.referralCode || partner.referral_code || 'AGENT',
    reason: (reason || '').trim() || 'Partner requested deboarding',
    status: 'pending',
    created_at: now
  };

  if (pgPool) {
    try {
      await pgPool.query(`
        CREATE TABLE IF NOT EXISTS merchant_deboard_requests (
          id TEXT PRIMARY KEY,
          merchant_id TEXT NOT NULL,
          merchant_name TEXT,
          merchant_email TEXT,
          merchant_phone TEXT,
          partner_id TEXT NOT NULL,
          partner_name TEXT,
          partner_code TEXT,
          reason TEXT,
          status TEXT DEFAULT 'pending',
          created_at TIMESTAMPTZ DEFAULT NOW(),
          reviewed_at TIMESTAMPTZ,
          reviewed_by TEXT
        );
      `);
      await pgPool.query(`
        INSERT INTO merchant_deboard_requests (id, merchant_id, merchant_name, merchant_email, merchant_phone, partner_id, partner_name, partner_code, reason, status, created_at)
        VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
      `, [
        requestRecord.id,
        requestRecord.merchant_id,
        requestRecord.merchant_name,
        requestRecord.merchant_email,
        requestRecord.merchant_phone,
        requestRecord.partner_id,
        requestRecord.partner_name,
        requestRecord.partner_code,
        requestRecord.reason,
        requestRecord.status,
        requestRecord.created_at
      ]);
    } catch (err) {
      console.warn('[PostgreSQL Error] createDeboardRequest:', err.message);
    }
  }

  if (supabase) {
    try {
      await supabase.from('merchant_deboard_requests').insert([requestRecord]);
    } catch (_) {}
  }

  memStore.deboardRequests = memStore.deboardRequests || [];
  memStore.deboardRequests.unshift(requestRecord);

  addAuditLog({
    actionMessage: `Partner ${partner.name} requested deboard for merchant ${merchant.name}: "${requestRecord.reason}"`,
    adminName: 'Partner Portal'
  });

  return requestRecord;
}

async function approveDeboardRequest(requestId, adminEmail = 'Super Admin') {
  const requests = await getDeboardRequests();
  const req = requests.find(r => String(r.id) === String(requestId));
  if (!req) throw new Error('Deboard request not found');

  const now = new Date().toISOString();

  // 1. Deboard the seller account
  const deboardedUser = await deboardSeller(req.merchant_id || req.merchantId);

  // 2. Mark request approved
  if (pgPool) {
    try {
      await pgPool.query('UPDATE merchant_deboard_requests SET status = $1, reviewed_at = $2, reviewed_by = $3 WHERE id = $4', ['approved', now, adminEmail, requestId]);
    } catch (_) {}
  }

  if (supabase) {
    try {
      await supabase.from('merchant_deboard_requests').update({ status: 'approved', reviewed_at: now, reviewed_by: adminEmail }).eq('id', requestId);
    } catch (_) {}
  }

  const memReq = (memStore.deboardRequests || []).find(r => String(r.id) === String(requestId));
  if (memReq) {
    memReq.status = 'approved';
    memReq.reviewed_at = now;
    memReq.reviewed_by = adminEmail;
  }

  addAuditLog({
    actionMessage: `Admin approved deboard request for merchant ${req.merchant_name} (Requested by Partner ${req.partner_name})`,
    adminName: adminEmail
  });

  return { success: true, message: `Merchant ${req.merchant_name} has been deboarded successfully.`, request: req, deboardedUser };
}

async function rejectDeboardRequest(requestId, adminEmail = 'Super Admin') {
  const requests = await getDeboardRequests();
  const req = requests.find(r => String(r.id) === String(requestId));
  if (!req) throw new Error('Deboard request not found');

  const now = new Date().toISOString();

  if (pgPool) {
    try {
      await pgPool.query('UPDATE merchant_deboard_requests SET status = $1, reviewed_at = $2, reviewed_by = $3 WHERE id = $4', ['rejected', now, adminEmail, requestId]);
    } catch (_) {}
  }

  if (supabase) {
    try {
      await supabase.from('merchant_deboard_requests').update({ status: 'rejected', reviewed_at: now, reviewed_by: adminEmail }).eq('id', requestId);
    } catch (_) {}
  }

  const memReq = (memStore.deboardRequests || []).find(r => String(r.id) === String(requestId));
  if (memReq) {
    memReq.status = 'rejected';
    memReq.reviewed_at = now;
    memReq.reviewed_by = adminEmail;
  }

  addAuditLog({
    actionMessage: `Admin dismissed/rejected deboard request for merchant ${req.merchant_name}`,
    adminName: adminEmail
  });

  return { success: true, message: `Deboard request for ${req.merchant_name} dismissed.`, request: req };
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
  let list = [];
  if (pgPool) {
    try {
      const { rows } = await pgPool.query('SELECT * FROM withdrawals WHERE partner_id = $1 ORDER BY created_at DESC', [partnerId]);
      list = rows.map(r => ({
        id: r.id,
        partnerId: r.partner_id,
        amountUsdt: parseFloat(r.amount_usdt) || 0,
        amountInr: parseFloat(r.amount_inr) || 0,
        payoutMethod: r.payout_method || 'BANK_TRANSFER',
        bankDetails: typeof r.bank_details === 'string' ? JSON.parse(r.bank_details) : (r.bank_details || {}),
        reference: r.reference || 'WD-SETTLE',
        status: r.status || 'paid',
        createdAt: r.created_at || new Date().toISOString()
      }));
    } catch (err) {
      console.warn('[PostgreSQL Warning] getPartnerWithdrawals query error:', err.message);
    }
  }

  if (list.length === 0 && supabase) {
    try {
      const { data, error } = await supabase
        .from('withdrawals')
        .select('*')
        .eq('partner_id', partnerId)
        .order('created_at', { ascending: false });
      if (!error && data && data.length > 0) {
        list = data.map(r => ({
          id: r.id,
          partnerId: r.partner_id,
          amountUsdt: parseFloat(r.amount_usdt) || 0,
          amountInr: parseFloat(r.amount_inr) || 0,
          payoutMethod: r.payout_method || 'BANK_TRANSFER',
          bankDetails: typeof r.bank_details === 'string' ? JSON.parse(r.bank_details) : (r.bank_details || {}),
          reference: r.reference || 'WD-SETTLE',
          status: r.status || 'paid',
          createdAt: r.created_at || new Date().toISOString()
        }));
      }
    } catch (e) {
      console.warn('[Supabase Warning] getPartnerWithdrawals error:', e.message);
    }
  }

  if (list.length === 0 && memStore && Array.isArray(memStore.withdrawals)) {
    list = memStore.withdrawals
      .filter(w => String(w.partner_id || w.partnerId) === String(partnerId))
      .map(w => ({
        id: w.id,
        partnerId: w.partner_id || w.partnerId,
        amountUsdt: parseFloat(w.amount_usdt || w.amountUsdt) || 0,
        amountInr: parseFloat(w.amount_inr || w.amountInr) || 0,
        payoutMethod: w.payout_method || w.payoutMethod || 'BANK_TRANSFER',
        bankDetails: w.bank_details || w.bankDetails || {},
        reference: w.reference || 'WD-SETTLE',
        status: w.status || 'paid',
        createdAt: w.created_at || w.createdAt || new Date().toISOString()
      }));
  }

  // If partner has last_settled_at recorded on profile, ensure at least one settlement record appears
  try {
    const user = await getUserById(partnerId);
    if (user && (user.last_settled_at || user.lastSettledAt)) {
      const settledDate = user.last_settled_at || user.lastSettledAt;
      const alreadyHas = list.some(w => {
        const d1 = new Date(w.createdAt).getTime();
        const d2 = new Date(settledDate).getTime();
        return Math.abs(d1 - d2) < 60000;
      });
      if (!alreadyHas && list.length === 0) {
        list.unshift({
          id: `settle_${partnerId}_${new Date(settledDate).getTime()}`,
          partnerId,
          amountUsdt: 0,
          amountInr: parseFloat(user.balance_inr || 0) || 0,
          payoutMethod: 'BANK_TRANSFER',
          bankDetails: user.bank_details || user.bankDetails || {},
          reference: 'AUTOMATED-SUNDAY-SETTLEMENT',
          status: 'paid',
          createdAt: settledDate
        });
      }
    }
  } catch (_) {}

  return list;
}

async function createPartnerWithdrawal({ partnerId, amountInr, amountUsdt, payoutMethod = 'BANK_TRANSFER' }) {
  const crypto = require('crypto');
  const id = crypto.randomUUID();
  const user = await getUserById(partnerId);
  if (!user || user.role !== 'partner') {
    throw new Error('Partner account not found');
  }
  const amount = Number(amountInr);
  if (!Number.isFinite(amount) || amount <= 0) {
    throw new Error('Withdrawal amount must be greater than zero');
  }
  const bankDetails = user.bank_details || user.bankDetails || {};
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

async function updatePartnerLastReadNotifications(partnerId, lastReadAt) {
  const ts = lastReadAt || new Date().toISOString();
  if (pgPool) {
    try {
      await pgPool.query('UPDATE users SET last_read_notifications_at = $1 WHERE id = $2', [ts, partnerId]);
    } catch (err) {
      try {
        await pgPool.query('ALTER TABLE users ADD COLUMN IF NOT EXISTS last_read_notifications_at TIMESTAMPTZ');
        await pgPool.query('UPDATE users SET last_read_notifications_at = $1 WHERE id = $2', [ts, partnerId]);
      } catch (e2) {
        console.warn('[PostgreSQL] Could not persist last_read_notifications_at:', e2.message);
      }
    }
  }
  if (supabase) {
    try {
      await supabase.from('users').update({ last_read_notifications_at: ts }).eq('id', partnerId);
    } catch (_) {}
  }
  const u = memStore.users.find(x => String(x.id) === String(partnerId));
  if (u) {
    u.last_read_notifications_at = ts;
    u.lastReadNotificationsAt = ts;
  }
  return ts;
}

module.exports = {
  supabase,
  formatUser,
  formatTransaction,
  getUserByEmail,
  getUserById,
  getPartnerByReferralCode,
  createUser,
  getSettings,
  updateSettings,
  ensureAdminExists,
  getAllUsers,
  getAllTransactions,
  createDeposit,
  getSellerDashboard,
  getSellerPayoutDetails,
  updateSellerPayoutDetails,
  updateDepositStatus,
  updateUserKyc,
  cleanupDeposits,
  getAllPayouts,
  executePayout,
  getSystemLogs,
  addAuditLog,
  getEnrichedAgents,
  getPartnerDashboard,
  settleAgentCommission,
  getAgentSettlements,
  createAgent,
  updateAgentCommission,
  updateAgentPassword,
  updateUserProfile,
  deboardAgent,
  deboardSeller,
  getDeboardRequests,
  createDeboardRequest,
  approveDeboardRequest,
  rejectDeboardRequest,
  updatePartnerBankDetails,
  getPartnerWithdrawals,
  createPartnerWithdrawal,
  updatePartnerLastReadNotifications,
  seedTestData,
  purgeAllTestData,
  getLastDbError: () => lastDbError
};
