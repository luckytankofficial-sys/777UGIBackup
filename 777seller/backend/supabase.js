const path = require('path');
const { createClient } = require('@supabase/supabase-js');
const bcrypt = require('bcryptjs');
const dotenv = require('dotenv');
let WebSocket;
try {
  WebSocket = require('ws');
} catch (_) {}

// Prefer runtime environment variables over local .env files so deployment variables win in production.
const hasRuntimeEnv = !!(process.env.SUPABASE_URL || process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_KEY || process.env.SUPABASE_ANON_KEY || process.env.JWT_SECRET);
if (!hasRuntimeEnv) {
  dotenv.config();
  dotenv.config({ path: path.resolve(__dirname, '../../.env') });
}

const supabaseUrl = process.env.SUPABASE_URL || '';
const supabaseServiceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY || '';
const supabaseKey = supabaseServiceRoleKey || process.env.SUPABASE_KEY || process.env.SUPABASE_ANON_KEY || '';

if (supabaseUrl && !supabaseServiceRoleKey && process.env.SUPABASE_KEY) {
  console.warn('⚠️ [Supabase] SUPABASE_KEY is set, but SUPABASE_SERVICE_ROLE_KEY is missing. For writes to users/transactions, use the service role key.');
}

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
} else {
  console.log('⚠️ [Supabase] SUPABASE_URL / SUPABASE_KEY not configured in backend/.env yet.');
  console.log('ℹ️ Running in memory-buffered mode until Supabase credentials are provided.');
}

// In-Memory store for when Supabase is not yet configured or for offline fallback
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
// Database Helper Methods (Works with Supabase or Fallback)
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
  if (supabase) {
    // Check referral_code or id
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

  if (supabase) {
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
  const adminPassword = 'admin';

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

    console.log('✅ [Admin] Initialized Super Admin account: admin@777.com / admin');
    return created;
  } catch (err) {
    console.error('⚠️ [Admin Init Error]:', err.message);

    if (err.message && /policy|permission|RLS|row-level|401|403/i.test(err.message)) {
      console.warn('⚠️ Supabase write access is blocked. Set SUPABASE_SERVICE_ROLE_KEY in the backend environment, not the publishable anon key.');
    }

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
    console.log('✅ [Admin] Fallback admin created in memory: admin@777.com / admin');
    return fallbackUser;
  }
}

// 7. Get All Users (For Admin Panel)
async function getAllUsers() {
  if (supabase) {
    const { data } = await supabase.from('users').select('*').order('created_at', { ascending: false });
    return (data || []).map(formatUser);
  }
  return memStore.users.map(formatUser);
}

// 8. Get All Deposits / Transactions
async function getAllTransactions() {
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
  if (supabase) {
    const { error } = await supabase
      .from('users')
      .update({ last_settled_at: now })
      .eq('id', agent.id);
    if (error) console.error('[Supabase Error] settleAgentCommission:', error.message);
  } else {
    const memUser = memStore.users.find(u => String(u.id) === String(agent.id));
    if (memUser) {
      memUser.last_settled_at = now;
      memUser.lastSettledAt = now;
    }
  }

  // Record settlement transaction in withdrawals / payouts history
  const settlementRecord = {
    id: require('crypto').randomUUID(),
    partner_id: agent.id,
    amount_usdt: settledAmountUsdt,
    amount_inr: settledAmountInr,
    payout_method: agent.bankDetails?.accountNumber ? 'BANK_TRANSFER' : (agent.bankDetails?.upiId ? 'UPI' : 'MANUAL_DISBURSEMENT'),
    bank_details: agent.bankDetails || {},
    reference: settleRef,
    status: 'paid',
    notes: notes || 'Admin Commission Settlement',
    created_at: now
  };

  if (supabase) {
    await supabase.from('withdrawals').insert([settlementRecord]);
  } else {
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
  seedTestData,
  purgeAllTestData
};
