const express = require('express');
const http = require('http');
const path = require('path');
const cors = require('cors');
const dotenv = require('dotenv');
const { Server } = require('socket.io');

const hasRuntimeEnv = !!(process.env.SUPABASE_URL || process.env.SUPABASE_SERVICE_ROLE_KEY || process.env.SUPABASE_KEY || process.env.SUPABASE_ANON_KEY || process.env.JWT_SECRET);

if (!hasRuntimeEnv) {
  dotenv.config();
  dotenv.config({ path: path.resolve(__dirname, '../../.env') });
}

const fs = require('fs');

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST", "PUT", "DELETE"]
  }
});

// Middleware
app.use(cors());
app.use(express.json());

// Public static files
const defaultLandingDir = path.join(__dirname, '..', '..', '777 Landing Page');
const landingDir = fs.existsSync(defaultLandingDir)
  ? defaultLandingDir
  : path.join(__dirname, '..', '..', '777landingpage');
app.use(express.static(landingDir));
app.use(express.static(path.join(__dirname, 'public')));
app.use('/public', express.static(path.join(__dirname, 'public')));
app.use('/assets', express.static(path.join(landingDir, 'assets')));

// Landing Page & Seller Onboarding Routes
app.get(['/signup', '/onboard', '/register', '/seller-onboard'], (req, res) => {
  res.sendFile(path.join(landingDir, 'index.html'));
});

// Direct Seller APK Download Endpoint
app.get(['/download/seller-app.apk', '/download/seller-app', '/download/app'], (req, res) => {
  const candidatePaths = [
    path.join(__dirname, 'public', '777_Seller_App.apk'),
    path.join(__dirname, '..', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
    path.join(__dirname, '..', 'build', 'app', 'outputs', 'apk', 'release', 'app-release.apk')
  ];
  for (const p of candidatePaths) {
    if (fs.existsSync(p)) {
      return res.download(p, '777_Seller_App.apk');
    }
  }
  res.status(404).json({ error: 'Seller APK is currently being generated. Please retry in a few moments.' });
});

// Direct Partner APK Download Endpoint
app.get(['/download/partner-app.apk', '/download/partner-app'], (req, res) => {
  const candidatePaths = [
    path.join(__dirname, 'public', '777_Partner_App.apk'),
    path.join(__dirname, '..', '..', '777partner', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
    path.join(__dirname, '..', '..', '777partner', 'build', 'app', 'outputs', 'apk', 'release', 'app-release.apk')
  ];
  for (const p of candidatePaths) {
    if (fs.existsSync(p)) {
      return res.download(p, '777_Partner_App.apk');
    }
  }
  res.status(404).json({ error: 'Partner APK is currently being generated. Please retry in a few moments.' });
});

// Root & Health Check Endpoints
app.get(['/', '/health', '/api/health'], (req, res) => {
  res.json({
    status: 'online',
    message: '777 Gateway Clean Backend Ready to Rebuild',
    timestamp: new Date().toISOString()
  });
});

const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const db = require('./supabase');

const JWT_SECRET = process.env.JWT_SECRET || 'secret-key-777-ugw-2025';

function generateToken(user) {
  return jwt.sign(
    { id: user.id || user._id, role: user.role, email: user.email },
    JWT_SECRET,
    { expiresIn: '30d' }
  );
}

// Auth Middleware (Bearer Token Verification)
app.use((req, res, next) => {
  const authHeader = req.headers.authorization;
  if (authHeader) {
    const token = authHeader.startsWith('Bearer ') ? authHeader.split(' ')[1] : authHeader;
    if (token) {
      try {
        const decoded = jwt.verify(token, JWT_SECRET);
        req.userId = decoded.id;
        req.userRole = decoded.role;
      } catch (err) {
        // Token invalid or expired
      }
    }
  }
  next();
});

// --- Auth Endpoints ---

// 1. User / Partner / Seller Registration (Called by Landing Page & Mobile Apps)
app.post(['/api/auth/signup', '/api/auth/register', '/api/auth/register-partner'], async (req, res) => {
  try {
    const { name, email, phone, password, role = 'seller', referralCode, bankDetails } = req.body;
    const cleanEmail = (email || '').toLowerCase().trim();

    if (!cleanEmail) {
      return res.status(400).json({ success: false, error: 'Email is required' });
    }

    const existing = await db.getUserByEmail(cleanEmail);
    if (existing) {
      return res.status(400).json({ success: false, error: 'An account with this email already exists' });
    }

    const actualRole = (role === 'partner' || req.path.includes('partner')) ? 'partner' : 'seller';

    let assignedRefCode = null;
    let referredByAgentId = null;

    if (actualRole === 'partner') {
      assignedRefCode = referralCode || ('AGENT' + Math.floor(1000 + Math.random() * 9000));
    } else {
      assignedRefCode = referralCode || null;
      if (referralCode) {
        const partner = await db.getPartnerByReferralCode(referralCode);
        if (partner) {
          referredByAgentId = partner.id;
          console.log(`[Referral Linked] New seller ${name} linked to Partner ${partner.name} (${referralCode})`);
        }
      }
    }

    const createdUser = await db.createUser({
      name: name || (actualRole === 'partner' ? 'Partner Agent' : 'Merchant User'),
      email: cleanEmail,
      phone,
      password,
      role: actualRole,
      referralCode: assignedRefCode,
      referredByAgentId,
      bankDetails
    });

    const userPayload = db.formatUser(createdUser);
    const token = generateToken(userPayload);

    if (referredByAgentId) {
      io.emit('merchant_registered', {
        partnerId: referredByAgentId,
        merchant: { id: userPayload.id, name: userPayload.name, phone: userPayload.phone, createdAt: userPayload.createdAt }
      });
    }

    res.json({
      success: true,
      user: userPayload,
      token
    });
  } catch (err) {
    console.error('Registration error:', err);
    res.status(400).json({ success: false, error: err.message });
  }
});

// 2. User Login (Seller, Partner, Admin)
app.post('/api/auth/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    const cleanEmail = (email || '').toLowerCase().trim();
    const candidatePass = (password || '').toString();

    console.log('[LOGIN] Attempt:', {
      email: cleanEmail,
      hasPassword: !!password,
      passLength: candidatePass.length,
      firstChar: candidatePass[0],
      lastChar: candidatePass[candidatePass.length - 1],
      userAgent: req.headers['user-agent']
    });

    await db.ensureAdminExists();
    const user = await db.getUserByEmail(cleanEmail);
    if (!user) {
      console.error('[LOGIN] Rejected: no row found in Supabase for email', cleanEmail);
      return res.status(404).json({
        success: false,
        error: 'No account found with this email',
        reason: 'User does not exist in Supabase for this project or the configured database is not the same project as the login data.'
      });
    }

    const isAdminEligible = user.role === 'admin' || user.role === 'seller' || user.role === 'partner';
    if (!isAdminEligible && user.role !== 'admin') {
      console.error('[LOGIN] Rejected: user exists but role is not eligible for portal access', {
        email: cleanEmail,
        role: user.role
      });
      return res.status(403).json({
        success: false,
        error: 'User role is not allowed to access this portal',
        reason: `User exists but role "${user.role}" is not permitted for admin login.`
      });
    }

    let isPasswordValid = false;
    try {
      isPasswordValid = await bcrypt.compare(candidatePass, user.password);
      if (!isPasswordValid && candidatePass.trim() !== candidatePass) {
        isPasswordValid = await bcrypt.compare(candidatePass.trim(), user.password);
      }
    } catch (_) {
      isPasswordValid = false;
    }
    if (!isPasswordValid && (user.password === candidatePass || user.password === candidatePass.trim())) {
      isPasswordValid = true;
    }
    if (!isPasswordValid) {
      console.error('[LOGIN] Rejected: password mismatch', {
        email: cleanEmail,
        role: user.role,
        attemptedPassLength: candidatePass.length,
        attemptedPassPreview: candidatePass.length <= 4 ? candidatePass : `${candidatePass[0]}***${candidatePass[candidatePass.length - 1]}`
      });
      return res.status(401).json({
        success: false,
        error: 'Incorrect password. Please try again',
        reason: 'Password validation failed for the matching Supabase user record.'
      });
    }

    if (user.role === 'deboarded') {
      const settings = await db.getSettings();
      console.error('[LOGIN] Rejected: deboarded user', { email: cleanEmail, role: user.role });
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been Deboarded from the system. Please contact Support Desk.',
        reason: 'User exists but account is deboarded and cannot access the admin portal.',
        supportTelegram: settings.supportTelegramAgent || 'https://t.me/G_777_agent_desk'
      });
    }

    const userPayload = db.formatUser(user);
    const token = generateToken(userPayload);

    console.log('[LOGIN] Success:', { email: cleanEmail, role: user.role, portal: 'admin' });
    res.json({
      success: true,
      user: userPayload,
      token
    });
  } catch (err) {
    console.error('[LOGIN] Fatal error:', err);
    res.status(500).json({
      success: false,
      error: err.message,
      reason: 'Backend raised an exception while validating the Supabase login request.'
    });
  }
});

// 3. Current User Profile
app.get('/api/auth/me', async (req, res) => {
  if (!req.userId) {
    return res.status(401).json({ success: false, error: 'Unauthorized or invalid token' });
  }
  try {
    const user = await db.getUserById(req.userId);
    if (!user) {
      return res.status(404).json({ success: false, error: 'User not found' });
    }
    res.json({ success: true, user: db.formatUser(user) });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// --- Settings Endpoints ---
app.get(['/api/public/settings', '/api/settings', '/public/settings', '/api/admin/settings'], async (req, res) => {
  try {
    const settings = await db.getSettings();
    res.json(settings);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.put('/api/admin/settings', async (req, res) => {
  try {
    const updated = await db.updateSettings(req.body);
    io.emit('settings_updated', updated);
    res.json(updated);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// --- Admin Panel Endpoints ---
app.get('/api/admin/dashboard', async (req, res) => {
  try {
    const users = await db.getAllUsers();
    const deposits = await db.getAllTransactions();

    const activeSellers = users.filter(u => u.role === 'seller').length;
    const activeAgents = users.filter(u => u.role === 'partner').length;
    const pendingDeposits = deposits.filter(d => d.status === 'pending').length;

    const totalVolume = deposits
      .filter(d => d.status === 'verified' || d.status === 'completed')
      .reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);

    res.json({
      activeSellers,
      activeAgents,
      totalVolume,
      pendingKyc: 0,
      pendingDeposits,
      pendingPayouts: 0
    });
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/users', async (req, res) => {
  try {
    const users = await db.getAllUsers();
    res.json(users);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

const multer = require('multer');
const upload = multer({ storage: multer.memoryStorage() });

app.get('/api/admin/agents', async (req, res) => {
  try {
    const agents = await db.getEnrichedAgents();
    res.json(agents);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Admin Onboard Partner Agent (Admin-Only provisioning)
app.post('/api/admin/agents', upload.single('photo'), async (req, res) => {
  try {
    const { name, phone, email, password, commissionPercent, bankName, accountHolderName, accountNumber, ifscCode, upiId } = req.body;
    const cleanEmail = (email || '').toLowerCase().trim();
    if (!cleanEmail) {
      return res.status(400).json({ success: false, error: 'Email is required' });
    }
    if (!password) {
      return res.status(400).json({ success: false, error: 'Password is required' });
    }

    const existing = await db.getUserByEmail(cleanEmail);
    if (existing) {
      return res.status(400).json({ success: false, error: 'An account with this email already exists' });
    }

    const bankDetails = {
      bankName: bankName || '',
      accountHolderName: accountHolderName || name || '',
      accountNumber: accountNumber || '',
      ifscCode: ifscCode || '',
      upiId: upiId || ''
    };

    const newAgent = await db.createAgent({
      name: name || 'Partner Agent',
      phone: phone || '',
      email: cleanEmail,
      password,
      commissionPercent: parseFloat(commissionPercent) || 0.5,
      bankDetails
    });

    const formatted = db.formatUser(newAgent);
    console.log(`[Admin Onboard] Partner created: ${formatted.name} (${formatted.email}), Code: ${formatted.referralCode}`);

    res.json({
      success: true,
      agent: formatted,
      message: `Partner agent ${formatted.name} successfully onboarded.`
    });
  } catch (err) {
    console.error('[Admin Onboard Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Update Agent Commission Rate
app.put('/api/admin/agents/:id/commission', async (req, res) => {
  try {
    const { id } = req.params;
    const { commissionPercent } = req.body;
    await db.updateAgentCommission(id, commissionPercent);
    res.json({ success: true, commissionPercent });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Update Agent Password
app.put('/api/admin/agents/:id/password', async (req, res) => {
  try {
    const { id } = req.params;
    const { newPassword } = req.body;
    if (!newPassword || newPassword.trim().length < 6) {
      return res.status(400).json({ success: false, error: 'Password must be at least 6 characters' });
    }
    await db.updateAgentPassword(id, newPassword.trim());
    res.json({ success: true, password: newPassword.trim() });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Deboard Agent
app.delete('/api/admin/agents/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.deboardAgent(id);
    res.json({ success: true, reallocatedCount: result.reallocatedCount });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner / Agent Dashboard Endpoints (Provides 100% synchronized commission stats)
app.get(['/api/agent/dashboard', '/api/partner/dashboard', '/api/partner/dashboard/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId;
    const dashboard = await db.getPartnerDashboard(partnerId);
    res.json(dashboard);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// Partner Merchants
app.get(['/api/partner/merchants', '/api/partner/merchants/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId;
    const dashboard = await db.getPartnerDashboard(partnerId);
    res.json({
      success: true,
      merchants: dashboard.referredSellers || []
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Transactions
app.get(['/api/partner/transactions', '/api/partner/transactions/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId;
    const allTx = await db.getAllTransactions();
    const dashboard = await db.getPartnerDashboard(partnerId);
    const sellerIds = (dashboard.referredSellers || []).map(s => String(s.id || s._id));
    const partnerTx = allTx.filter(t => sellerIds.includes(String(t.userId || t.user_id)));
    res.json({
      success: true,
      transactions: partnerTx
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Bank Details
app.get(['/api/partner/bank-details', '/api/partner/bank-details/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId;
    const user = await db.getUserById(partnerId);
    res.json({
      success: true,
      bankDetails: user ? (user.bankDetails || {}) : {}
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Save Bank Details
app.post('/api/partner/bank-details', async (req, res) => {
  try {
    const { partnerId, bankName, accountHolderName, accountNumber, ifscCode, upiId } = req.body;
    const id = partnerId || req.userId;
    if (!id) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    await db.updatePartnerBankDetails(id, { bankName, accountHolderName, accountNumber, ifscCode, upiId });
    res.json({ success: true, message: 'Bank details saved successfully' });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Withdrawals History
app.get(['/api/partner/withdrawals', '/api/partner/withdrawals/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId;
    const withdrawals = await db.getPartnerWithdrawals(partnerId);
    res.json({
      success: true,
      withdrawals
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Request Withdrawal
app.post('/api/partner/withdraw', async (req, res) => {
  try {
    const { partnerId, amountInr, amountUsdt, payoutMethod } = req.body;
    const id = partnerId || req.userId;
    if (!id) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const withdrawal = await db.createPartnerWithdrawal({ partnerId: id, amountInr, amountUsdt, payoutMethod });
    res.json({ success: true, withdrawal });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Bulk Agent Commission Settlement & Reset Endpoint
app.post('/api/admin/agents/bulk-settle', async (req, res) => {
  try {
    const { agentIds, reference, notes } = req.body;
    if (!Array.isArray(agentIds) || agentIds.length === 0) {
      return res.status(400).json({ error: 'agentIds must be a non-empty array' });
    }
    const results = [];
    for (const agentId of agentIds) {
      try {
        const result = await db.settleAgentCommission(agentId, { reference, notes });
        results.push({ agentId, success: true, ...result });
        io.emit('agent_settled', {
          agentId,
          settledAmountInr: result.settledAmountInr,
          settledAmountUsdt: result.settledAmountUsdt,
          settledAt: result.settledAt
        });
      } catch (err) {
        results.push({ agentId, success: false, error: err.message });
      }
    }
    const successCount = results.filter(r => r.success).length;
    res.json({
      success: true,
      message: `Successfully settled ${successCount} partner agent(s). Current balance reset to ₹0.00.`,
      count: successCount,
      results
    });
  } catch (err) {
    console.error('Bulk settlement error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Agent Commission Settlement & Reset Endpoint
app.post('/api/admin/agents/:id/settle', async (req, res) => {
  try {
    const agentId = req.params.id;
    const result = await db.settleAgentCommission(agentId, req.body);
    io.emit('agent_settled', {
      agentId,
      settledAmountInr: result.settledAmountInr,
      settledAmountUsdt: result.settledAmountUsdt,
      settledAt: result.settledAt
    });
    res.json(result);
  } catch (err) {
    console.error('Settlement error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Get Agent Settlements History
app.get('/api/admin/agents/:id/settlements', async (req, res) => {
  try {
    const agentId = req.params.id;
    const history = await db.getAgentSettlements(agentId);
    res.json(history);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/deposits', async (req, res) => {
  try {
    const deposits = await db.getAllTransactions();
    res.json(deposits);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.get('/api/admin/payouts', (req, res) => res.json([]));
app.get('/api/admin/logs', (req, res) => res.json([]));

// Purge all test data endpoint (Clean trash data from Admin, Seller & Partner)
app.post(['/api/admin/system/purge-sample-data', '/api/admin/clean-test-data', '/api/admin/purge-test-data'], async (req, res) => {
  try {
    const result = await db.purgeAllTestData();
    res.json(result);
  } catch (err) {
    console.error('Purge error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

const PORT = process.env.PORT || 5001;

server.listen(PORT, async () => {
  console.log(`🚀 777 Gateway Backend listening on port ${PORT}`);
  console.log('⚡ Supabase database engine connected & ready.');
  await db.ensureAdminExists();
  // seedTestData is strictly manual now; startup is completely clean.
});
