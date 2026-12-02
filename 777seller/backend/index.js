const express = require('express');
const http = require('http');
const path = require('path');
const cors = require('cors');
const dotenv = require('dotenv');
const { Server } = require('socket.io');

process.on('uncaughtException', (err) => {
  console.error('⚠️ [Process] Uncaught exception caught safely:', err?.message || err);
});

process.on('unhandledRejection', (reason) => {
  console.error('⚠️ [Process] Unhandled rejection caught safely:', reason?.message || reason);
});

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

const { initMessenger, broadcastSettlementDeskMessage } = require('./messenger');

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
  if (process.env.SELLER_PORTAL_URL) {
    return res.redirect(`${process.env.SELLER_PORTAL_URL.replace(/\/+$/, '')}/download/seller-app.apk`);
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

// Direct 777 Messenger APK Download Endpoint
app.get(['/download/messenger-app.apk', '/download/messenger-app'], (req, res) => {
  const candidatePaths = [
    path.join(__dirname, 'public', '777_Messenger_App.apk'),
    path.join(__dirname, '..', '..', '777 Messanger', 'messenger_mobile', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
  ];
  for (const p of candidatePaths) {
    if (fs.existsSync(p)) {
      return res.download(p, '777_Messenger_App.apk');
    }
  }
  res.status(404).json({ error: 'Messenger APK is currently being generated. Please retry in a few moments.' });
});

// Zero-Login Web Call Room Gateway for Customers & Merchants
app.get(['/room/:roomId', '/call/:roomId'], (req, res) => {
  const callHtmlPath = path.join(__dirname, 'public', 'call', 'index.html');
  if (fs.existsSync(callHtmlPath)) {
    return res.sendFile(callHtmlPath);
  }
  res.status(404).send('Meeting room gateway not found.');
});

const tunnel = require('./tunnel');

// Root & Health Check Endpoints
app.get(['/', '/health', '/api/health'], async (req, res) => {
  const publicPortalUrl = tunnel.getPublicUrl() || `https://${req.headers.host || 'localhost:5001'}`;
  let admin = null;
  try {
    admin = await db.getUserByEmail('RockyMerchant');
  } catch (_) {}

  res.json({
    status: 'online',
    message: '777 Gateway Clean Backend Ready to Rebuild',
    publicPortalUrl,
    database: {
      connected: !!admin,
      adminUsername: admin ? admin.name : null,
      adminEmail: admin ? admin.email : null,
      lastError: db.getLastDbError ? db.getLastDbError() : null
    },
    timestamp: new Date().toISOString()
  });
});

// Public Portal URL & Onboarding Gateway Info
app.get(['/api/public/portal-info', '/api/portal-url', '/api/public/portal-url'], async (req, res) => {
  try {
    const settings = await db.getSettings();
    const rawUrl = settings.publicPortalUrl || tunnel.getPublicUrl() || '';
    const publicUrl = (rawUrl && !rawUrl.includes('loca.lt') && !rawUrl.includes('backend777'))
      ? rawUrl
      : 'https://sellerregistration777.vercel.app';
    res.json({
      success: true,
      publicPortalUrl: publicUrl,
      sellerSignupUrl: `${publicUrl}/signup`,
      sellerDownloadUrl: `${publicUrl}/download/seller-app.apk`,
      partnerDownloadUrl: `${publicUrl}/download/partner-app.apk`,
      isTunnelActive: !!tunnel.getPublicUrl()
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

const jwt = require('jsonwebtoken');
const bcrypt = require('bcryptjs');
const db = require('./supabase');

const JWT_SECRET = process.env.JWT_SECRET || '777-ugi-secret-key-2025-secure-auth-token-prod';
if (!JWT_SECRET || JWT_SECRET.length < 32) {
  throw new Error('JWT_SECRET is required and must be at least 32 characters');
}

// In-memory persistent buffer for real-time Partner notifications
const partnerEventLogs = [];
function recordPartnerNotification(notif) {
  if (!notif) return;
  partnerEventLogs.unshift(notif);
  if (partnerEventLogs.length > 1000) partnerEventLogs.pop();
}
// OTP System has been completely removed - authentication & changes rely directly on account password

function generateToken(user) {
  return jwt.sign(
    { id: user.id || user._id, role: user.role, email: user.email },
    JWT_SECRET,
    { expiresIn: '30d' }
  );
}

// Auth Middleware (Bearer Token Verification & Live Deboard Check)
app.use(async (req, res, next) => {
  const authHeader = req.headers.authorization;
  if (authHeader) {
    const token = authHeader.startsWith('Bearer ') ? authHeader.split(' ')[1] : authHeader;
    if (token) {
      try {
        const decoded = jwt.verify(token, JWT_SECRET);
        req.userId = decoded.id;
        req.userRole = decoded.role;
        req.userEmail = decoded.email;

        // Check if user account has been deboarded by administration
        if (decoded.id) {
          const liveUser = await db.getUserById(decoded.id);
          if (liveUser) {
            req.userRole = liveUser.role;
            if (liveUser.role === 'deboarded' || liveUser.deboarded_at) {
              return res.status(403).json({
                success: false,
                isDeboarded: true,
                error: 'You have been deboarded from the system.',
                message: 'You have been deboarded from the system. Please contact customer support for more assistance.'
              });
            }
          }
        }
      } catch (err) {
        // Token invalid or expired
      }
    }
  }
  next();
});

function requireAuth(req, res, next) {
  if (!req.userId) {
    return res.status(401).json({ success: false, error: 'Authentication required' });
  }
  next();
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.userId) {
      return res.status(401).json({ success: false, error: 'Authentication required' });
    }
    if (!roles.includes(req.userRole)) {
      return res.status(403).json({ success: false, error: 'Insufficient permissions' });
    }
    next();
  };
}

// --- Auth Endpoints ---

// 1. User / Partner / Seller Registration (Called by Landing Page & Mobile Apps)
app.post(['/api/auth/signup', '/api/auth/register', '/api/auth/register-partner'], async (req, res) => {
  try {
    const { name, email, phone, password, role = 'seller', referralCode, bankDetails } = req.body;
    const cleanEmail = (email || '').toLowerCase().trim();

    if (!cleanEmail) {
      return res.status(400).json({ success: false, error: 'Email is required' });
    }
    if (!password || String(password).length < 8) {
      return res.status(400).json({ success: false, error: 'Password must be at least 8 characters' });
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
      if (!referredByAgentId) {
        const settings = await db.getSettings();
        if (settings && settings.defaultAgentId) {
          referredByAgentId = settings.defaultAgentId;
        } else {
          const allUsers = await db.getAllUsers();
          const firstPartner = allUsers.find(u => u.role === 'partner');
          if (firstPartner) {
            referredByAgentId = firstPartner.id;
          }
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
      const notif = {
        id: `signup_${userPayload.id}`,
        partnerId: referredByAgentId,
        type: 'signup',
        title: 'New Merchant Joined! 🎉',
        body: `Seller ${userPayload.name || userPayload.phone || 'User'} registered with your referral link.`,
        timestamp: userPayload.createdAt || new Date().toISOString(),
        data: { merchantId: userPayload.id, name: userPayload.name, phone: userPayload.phone }
      };
      recordPartnerNotification(notif);
      io.emit('merchant_registered', {
        partnerId: referredByAgentId,
        merchant: { id: userPayload.id, name: userPayload.name, phone: userPayload.phone, createdAt: userPayload.createdAt }
      });
      io.emit('partner_notification', { partnerId: referredByAgentId, notification: notif });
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
    const { email, username, identifier: bodyId, password } = req.body;
    const identifier = (username || email || bodyId || '').toLowerCase().trim();
    const candidatePass = (password || '').toString();

    console.log('[LOGIN] Attempt:', {
      identifier,
      hasPassword: !!password,
      userAgent: req.headers['user-agent']
    });

    await db.ensureAdminExists();
    const user = await db.getUserByEmail(identifier);
    if (!user) {
      console.error('[LOGIN] Rejected: no row found in database for identifier', identifier);
      return res.status(404).json({
        success: false,
        error: 'No account found with this username / email',
        reason: 'User does not exist in the database.'
      });
    }

    const isAdminEligible = user.role === 'admin' || user.role === 'seller' || user.role === 'partner';
    if (!isAdminEligible && user.role !== 'admin') {
      console.error('[LOGIN] Rejected: user exists but role is not eligible for portal access', {
        identifier,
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
        identifier,
        role: user.role,
      });
      return res.status(401).json({
        success: false,
        error: 'Incorrect password. Please try again',
        reason: 'Password validation failed for the matching Supabase user record.'
      });
    }

    if (user.role === 'deboarded') {
      const settings = await db.getSettings();
      console.error('[LOGIN] Rejected: deboarded user', { identifier, role: user.role });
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

    console.log('[LOGIN] Success:', { identifier, role: user.role, portal: 'admin' });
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
    if (user.role === 'deboarded') {
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been Deboarded from the system. Please contact Support Desk.'
      });
    }
    res.json({ success: true, user: db.formatUser(user) });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post('/api/auth/verify-password', requireAuth, async (req, res) => {
  try {
    const user = await db.getUserById(req.userId);
    const password = String(req.body?.password || '');
    const valid = !!user?.password && await bcrypt.compare(password, user.password);
    if (!valid) return res.status(401).json({ success: false, error: 'Incorrect password' });
    res.json({ success: true });
  } catch (err) {
    res.status(500).json({ success: false, error: 'Password verification failed' });
  }
});

// 3b. Update User Profile / Account Details
app.all(['/api/auth/profile', '/api/seller/profile', '/api/user/profile'], async (req, res) => {
  if (req.method !== 'PUT' && req.method !== 'POST') {
    return res.status(405).json({ success: false, error: 'Method not allowed' });
  }
  const userId = req.userId;
  if (!userId) {
    return res.status(401).json({ success: false, error: 'Unauthorized: User authentication required.' });
  }
  try {
    const { name, phone, email, password, currentPassword } = req.body;
    const updated = await db.updateUserProfile(userId, { name, phone, email, password, currentPassword });
    res.json({
      success: true,
      message: 'Account details updated successfully.',
      user: db.formatUser(updated)
    });
  } catch (err) {
    console.error('[Update Profile Error]:', err.message);
    res.status(400).json({ success: false, error: err.message });
  }
});

// --- Settings Endpoints ---
app.get(['/api/public/settings', '/api/settings', '/public/settings'], async (req, res) => {
  try {
    res.set('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate, max-age=0');
    res.set('Pragma', 'no-cache');
    res.set('Expires', '0');
    res.set('Surrogate-Control', 'no-store');
    const settings = await db.getSettings();
    res.json(settings);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

app.use('/api/admin', requireRole('admin'));

app.get('/api/admin/settings', async (req, res) => {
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

    // Calculate valid UNSETTLED OTC trading volume (deducts settled volume upon settlement!)
    const enrichedAgents = await db.getEnrichedAgents();
    const agentSettledMap = new Map();
    enrichedAgents.forEach(a => {
      const ls = a.lastSettledAt || a.last_settled_at;
      if (ls) {
        agentSettledMap.set(String(a.id || a._id), new Date(ls).getTime());
      }
    });

    const isTxSettled = (d) => {
      if (d.isSettled || d.is_settled || d.settledAt || d.settled_at) return true;
      const pid = String(d.partnerId || d.partner_id || '');
      if (pid && agentSettledMap.has(pid)) {
        const sTime = agentSettledMap.get(pid);
        const dTime = new Date(d.createdAt || d.created_at || 0).getTime();
        if (dTime <= sTime) return true;
      }
      const uid = String(d.userId || d.user_id || '');
      const u = users.find(x => String(x.id || x._id) === uid);
      if (u) {
        const refId = String(u.referredByAgentId || u.referred_by_agent_id || '');
        if (refId && agentSettledMap.has(refId)) {
          const sTime = agentSettledMap.get(refId);
          const dTime = new Date(d.createdAt || d.created_at || 0).getTime();
          if (dTime <= sTime) return true;
        }
      }
      return false;
    };

    const validVolumeDeposits = deposits.filter(d => {
      const st = (d.status || '').toLowerCase();
      return ['approved', 'verified', 'completed', 'paid', 'confirmed'].includes(st) && !isTxSettled(d);
    });

    let totalVolume = validVolumeDeposits.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
    if (totalVolume === 0 && deposits.length > 0) {
      const nonRejectedUnsettled = deposits.filter(d => (d.status || '').toLowerCase() !== 'rejected' && !isTxSettled(d));
      totalVolume = nonRejectedUnsettled.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
    }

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
const uploadDir = path.join(__dirname, 'uploads');
if (!fs.existsSync(uploadDir)) {
  fs.mkdirSync(uploadDir, { recursive: true });
}
const diskStorage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, uploadDir),
  filename: (req, file, cb) => {
    const unique = Date.now() + '-' + Math.round(Math.random() * 1E9);
    const ext = path.extname(file.originalname || '') || '.jpg';
    cb(null, `${file.fieldname}-${unique}${ext}`);
  }
});
const upload = multer({
  storage: diskStorage,
  limits: { fileSize: 5 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const allowed = ['image/jpeg', 'image/png', 'image/webp'];
    cb(null, allowed.includes(file.mimetype));
  }
});
app.use('/uploads', express.static(uploadDir));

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

    const notif = {
      id: `comm_${id}_${Date.now()}`,
      partnerId: id,
      type: 'commission_changed',
      title: 'Commission Rate Updated 📈',
      body: `Your partner commission rate has been updated to ${commissionPercent}% by Admin.`,
      timestamp: new Date().toISOString(),
      data: { commissionPercent }
    };
    recordPartnerNotification(notif);
    io.emit('partner_notification', { partnerId: id, notification: notif });
    io.emit('partner_commission_updated', { partnerId: id, commissionPercent });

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
    res.json({ success: true, message: 'Agent password updated successfully' });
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

// Admin Deboard Seller / Merchant
app.delete(['/api/admin/sellers/:id', '/api/admin/merchants/:id', '/api/admin/users/:id'], async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.deboardSeller(id);
    console.log(`[DEBOARD] Deboarded seller ${id}:`, result?.name || id);
    res.json({ success: true, message: 'Seller deboarded successfully', user: result });
  } catch (err) {
    console.error(`[DEBOARD ERROR]`, err);
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post(['/api/admin/sellers/:id/deboard', '/api/admin/merchants/:id/deboard'], async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.deboardSeller(id);
    console.log(`[DEBOARD] Deboarded seller ${id}:`, result?.name || id);
    res.json({ success: true, message: 'Seller deboarded successfully', user: result });
  } catch (err) {
    console.error(`[DEBOARD ERROR]`, err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// ==========================================
// Merchant Deboard Requests (Partner -> Admin)
// ==========================================
app.post(['/api/partner/merchants/:id/request-deboard', '/partner/merchants/:id/request-deboard'], async (req, res) => {
  try {
    const merchantId = req.params.id;
    const partnerId = req.body.partnerId || req.userId;
    const reason = req.body.reason;
    if (!merchantId) return res.status(400).json({ success: false, error: 'Merchant ID is required' });
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });

    const request = await db.createDeboardRequest({ merchantId, partnerId, reason });
    io.emit('new_deboard_request', request);
    res.json({ success: true, message: 'Deboard request submitted to Admin successfully', request });
  } catch (err) {
    console.error('Deboard request error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

app.get(['/api/admin/merchants/deboard-requests', '/admin/merchants/deboard-requests'], async (req, res) => {
  try {
    const raw = await db.getDeboardRequests();
    const formatted = (raw || []).map(r => ({
      id: r.id,
      merchantId: r.merchant_id || r.merchantId,
      merchant_id: r.merchant_id || r.merchantId,
      merchantName: r.merchant_name || r.merchantName || 'Merchant',
      merchant_name: r.merchant_name || r.merchantName || 'Merchant',
      merchantEmail: r.merchant_email || r.merchantEmail || '',
      merchant_email: r.merchant_email || r.merchantEmail || '',
      merchantPhone: r.merchant_phone || r.merchantPhone || '',
      merchant_phone: r.merchant_phone || r.merchantPhone || '',
      partnerId: r.partner_id || r.partnerId,
      partner_id: r.partner_id || r.partnerId,
      partnerName: r.partner_name || r.partnerName || 'Partner Agent',
      partner_name: r.partner_name || r.partnerName || 'Partner Agent',
      partnerCode: r.partner_code || r.partnerCode || '',
      partner_code: r.partner_code || r.partnerCode || '',
      reason: r.reason || '',
      status: r.status || 'pending',
      createdAt: r.created_at || r.createdAt || new Date().toISOString(),
      created_at: r.created_at || r.createdAt || new Date().toISOString()
    })).filter(r => (r.status || '').toLowerCase() === 'pending');

    res.json(formatted);
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post(['/api/admin/merchants/deboard-requests/:id/approve', '/admin/merchants/deboard-requests/:id/approve'], async (req, res) => {
  try {
    const { id } = req.params;
    const adminEmail = req.body.adminEmail || 'Super Admin';
    const result = await db.approveDeboardRequest(id, adminEmail);
    io.emit('deboard_request_resolved', { requestId: id, status: 'approved' });
    res.json(result);
  } catch (err) {
    console.error('Approve deboard request error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

app.post(['/api/admin/merchants/deboard-requests/:id/reject', '/admin/merchants/deboard-requests/:id/reject'], async (req, res) => {
  try {
    const { id } = req.params;
    const adminEmail = req.body.adminEmail || 'Super Admin';
    const result = await db.rejectDeboardRequest(id, adminEmail);
    io.emit('deboard_request_resolved', { requestId: id, status: 'rejected' });
    res.json(result);
  } catch (err) {
    console.error('Reject deboard request error:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

app.use(['/api/partner', '/api/agent', '/partner', '/agent'], async (req, res, next) => {
  if (req.userId) {
    if (!['partner', 'agent', 'admin'].includes(req.userRole)) {
      return res.status(403).json({ success: false, error: 'Insufficient permissions' });
    }
  }
  next();
});

// Partner / Agent Dashboard Endpoints (Provides 100% synchronized commission stats)
app.get(['/api/agent/dashboard', '/api/partner/dashboard', '/api/partner/dashboard/:partnerId', '/agent/dashboard', '/partner/dashboard', '/partner/dashboard/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const dashboard = await db.getPartnerDashboard(partnerId);
    if (dashboard.isDeboarded || dashboard.partner?.role === 'deboarded') {
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been deboarded from the system.',
        message: 'You have been deboarded from the system. Please contact customer support for more assistance.',
        dashboard
      });
    }
    res.json(dashboard);
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Merchants
app.get(['/api/partner/merchants', '/api/partner/merchants/:partnerId', '/partner/merchants', '/partner/merchants/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const user = await db.getUserById(partnerId);
    if (user && (user.role === 'deboarded' || user.deboarded_at)) {
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been deboarded from the system.',
        message: 'You have been deboarded from the system. Please contact customer support for more assistance.'
      });
    }
    const dashboard = await db.getPartnerDashboard(partnerId);
    if (dashboard.isDeboarded) {
      return res.status(403).json(dashboard);
    }
    res.json({
      success: true,
      merchants: dashboard.referredSellers || []
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Transactions
app.get(['/api/partner/transactions', '/api/partner/transactions/:partnerId', '/partner/transactions', '/partner/transactions/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const user = await db.getUserById(partnerId);
    if (user && (user.role === 'deboarded' || user.deboarded_at)) {
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been deboarded from the system.',
        message: 'You have been deboarded from the system. Please contact customer support for more assistance.'
      });
    }
    const allTx = await db.getAllTransactions();
    const dashboard = await db.getPartnerDashboard(partnerId);
    if (dashboard.isDeboarded) {
      return res.status(403).json(dashboard);
    }
    const partnerIdStr = String(partnerId);
    const sellerIdSet = new Set((dashboard.referredSellers || []).map(s => String(s.id || s._id)));
    const allUsers = await db.getAllUsers();
    allUsers
      .filter(u => String(u.referred_by_agent_id || u.referredByAgentId) === partnerIdStr)
      .forEach(u => sellerIdSet.add(String(u.id || u._id)));

    // Return all transactions for this partner, including pending, verified, approved, and paid
    const partnerTx = allTx.filter(t => {
      const matchSeller = sellerIdSet.has(String(t.userId || t.user_id));
      const matchPartner = String(t.partnerId || t.partner_id) === partnerIdStr;
      return matchSeller || matchPartner;
    });
    res.json({
      success: true,
      transactions: partnerTx
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Bank Details
app.get(['/api/partner/bank-details', '/api/partner/bank-details/:partnerId', '/partner/bank-details', '/partner/bank-details/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID required' });
    const user = await db.getUserById(partnerId);
    if (user && (user.role === 'deboarded' || user.deboarded_at)) {
      return res.status(403).json({
        success: false,
        isDeboarded: true,
        error: 'You have been deboarded from the system.',
        message: 'You have been deboarded from the system. Please contact customer support for more assistance.'
      });
    }
    let bankDetails = {};
    if (user) {
      bankDetails = user.bankDetails || user.bank_details || {};
      if (typeof bankDetails === 'string') {
        try { bankDetails = JSON.parse(bankDetails); } catch (_) {}
      }
    }
    res.json({
      success: true,
      bankDetails
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Save Bank Details
app.post(['/api/partner/bank-details', '/api/partner/bank-details/:partnerId'], async (req, res) => {
  try {
    const { bankName, accountHolderName, accountNumber, ifscCode, upiId } = req.body;
    const id = req.body.partnerId || req.params.partnerId || req.userId;
    if (!id) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    await db.updatePartnerBankDetails(id, { bankName, accountHolderName, accountNumber, ifscCode, upiId });
    res.json({ success: true, message: 'Bank details saved successfully' });
  } catch (err) {
    console.error('[Update Bank Details Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Withdrawals History
app.get(['/api/partner/withdrawals', '/api/partner/withdrawals/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const withdrawals = await db.getPartnerWithdrawals(partnerId);
    res.json({
      success: true,
      withdrawals
    });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Live Notification Feed (Referred signups, USDT deposits, approvals, rejections, payouts, commission rate changes)
app.get(['/api/partner/notifications', '/partner/notifications', '/api/partner/notifications/:partnerId', '/partner/notifications/:partnerId'], async (req, res) => {
  try {
    const partnerId = req.params.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });

    const partnerUser = await db.getUserById(partnerId);
    const notifications = [];
    const seenIds = new Set();

    // 1. Any logged real-time events for this partner
    const logged = partnerEventLogs.filter(e => String(e.partnerId) === String(partnerId));
    for (const item of logged) {
      if (!seenIds.has(item.id)) {
        seenIds.add(item.id);
        notifications.push(item);
      }
    }

    // 2. Synthesize merchant signups for this partner
    const allUsers = await db.getAllUsers();
    const referredMerchants = allUsers.filter(u => String(u.referred_by_agent_id || u.referredByAgentId) === String(partnerId));
    for (const m of referredMerchants) {
      const id = `signup_${m.id}`;
      if (!seenIds.has(id)) {
        seenIds.add(id);
        notifications.push({
          id,
          partnerId,
          type: 'signup',
          title: 'New Merchant Joined! 🎉',
          body: `Merchant ${m.name || m.phone || 'User'} registered via your referral link.`,
          timestamp: m.created_at || m.createdAt || new Date().toISOString(),
          data: { merchantId: m.id, name: m.name, phone: m.phone }
        });
      }
    }

    // 3. Synthesize merchant deposits & approval/rejection status
    const allTx = await db.getAllTransactions();
    const merchantIds = new Set(referredMerchants.map(m => String(m.id || m._id)));
    const partnerTx = allTx.filter(t => String(t.partnerId || t.partner_id) === String(partnerId) || merchantIds.has(String(t.userId || t.user_id)));

    const commRate = parseFloat(partnerUser?.commission_percent || partnerUser?.commissionPercent || 0.5) / 100;

    for (const tx of partnerTx) {
      const st = (tx.status || '').toLowerCase();
      // Deposit created notification
      const depId = `tx_${tx.id}_deposit`;
      if (!seenIds.has(depId)) {
        seenIds.add(depId);
        notifications.push({
          id: depId,
          partnerId,
          type: 'deposit_created',
          title: 'Merchant USDT Deposit ⚡',
          body: `Referred merchant deposited ${tx.amountUsdt} USDT (${tx.network}). Awaiting verification.`,
          timestamp: tx.createdAt || tx.created_at,
          data: { txId: tx.id, amountUsdt: tx.amountUsdt, network: tx.network }
        });
      }

      // Status notifications: approved or rejected
      if (['approved', 'paid', 'verified', 'rejected'].includes(st)) {
        const isApproved = st === 'approved' || st === 'paid';
        const isRejected = st === 'rejected';
        const statusId = `tx_${tx.id}_${st}`;
        if (!seenIds.has(statusId)) {
          seenIds.add(statusId);
          const commEarned = tx.commissionAmount || (tx.amountUsdt * (tx.rateLockedInr || 92.5) * commRate);
          notifications.push({
            id: statusId,
            partnerId,
            type: isApproved ? 'deposit_approved' : (isRejected ? 'deposit_rejected' : 'deposit_verified'),
            title: isApproved
              ? 'Deposit Approved & Commission Credited! ✅'
              : (isRejected ? 'Deposit Rejected ❌' : 'Deposit Verified ⚡'),
            body: isApproved
              ? `Deposit of ${tx.amountUsdt} USDT was APPROVED! ₹${Math.round(commEarned).toLocaleString('en-IN')} added to your commission balance.`
              : (isRejected
                  ? `Deposit of ${tx.amountUsdt} USDT was REJECTED by Admin.`
                  : `Deposit of ${tx.amountUsdt} USDT has been verified.`),
            timestamp: tx.payout?.paidAt || tx.updatedAt || tx.createdAt || tx.created_at,
            data: { txId: tx.id, status: st, amountUsdt: tx.amountUsdt }
          });
        }
      }
    }

    // 4. Synthesize settled payouts / withdrawals
    const withdrawals = await db.getPartnerWithdrawals(partnerId);
    for (const wd of withdrawals) {
      const wdId = `wd_${wd.id}_${wd.status || 'paid'}`;
      if (!seenIds.has(wdId)) {
        seenIds.add(wdId);
        notifications.push({
          id: wdId,
          partnerId,
          type: 'payout_settled',
          title: 'Weekly Commission Settled! 💰',
          body: `Payout of ₹${(wd.amountInr || 0).toLocaleString('en-IN')} (${wd.amountUsdt || 0} USDT) has been processed to your registered bank account (Ref: ${wd.reference || 'SETTLED'}).`,
          timestamp: wd.createdAt,
          data: { withdrawalId: wd.id, amountInr: wd.amountInr, amountUsdt: wd.amountUsdt, reference: wd.reference }
        });
      }
    }

    // Sort newest first
    notifications.sort((a, b) => new Date(b.timestamp).getTime() - new Date(a.timestamp).getTime());

    const lastReadAt = partnerUser?.lastReadNotificationsAt || partnerUser?.last_read_notifications_at;
    const lastReadTime = lastReadAt ? new Date(lastReadAt).getTime() : 0;

    notifications.forEach(n => {
      const notifTime = n.timestamp ? new Date(n.timestamp).getTime() : 0;
      n.isRead = Boolean(lastReadTime > 0 && notifTime <= lastReadTime);
    });

    res.json({
      success: true,
      lastReadAt: lastReadAt || null,
      unreadCount: notifications.filter(n => !n.isRead).length,
      notifications
    });
  } catch (err) {
    console.error('[Partner Notifications Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Mark All Notifications Read
app.post(['/api/partner/notifications/mark-read', '/partner/notifications/mark-read'], async (req, res) => {
  try {
    const partnerId = req.body.partnerId || req.userId || req.query.partnerId;
    if (!partnerId) return res.status(400).json({ success: false, error: 'Partner ID is required' });
    const lastReadAt = req.body.lastReadAt || new Date().toISOString();
    await db.updatePartnerLastReadNotifications(partnerId, lastReadAt);
    res.json({ success: true, lastReadAt });
  } catch (err) {
    res.status(500).json({ success: false, error: err.message });
  }
});

// Partner Request Withdrawal
app.post('/api/partner/withdraw', async (req, res) => {
  try {
    const { amountInr, amountUsdt, payoutMethod } = req.body;
    const id = req.body.partnerId || req.userId;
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
        const settleNotif = {
          id: `wd_settle_${agentId}_${Date.now()}`,
          partnerId: agentId,
          type: 'payout_settled',
          title: 'Weekly Commission Settled! 💰',
          body: `Commission settlement of ₹${(result.settledAmountInr || 0).toLocaleString('en-IN')} (${result.settledAmountUsdt || 0} USDT) completed to your registered bank account.`,
          timestamp: result.settledAt || new Date().toISOString(),
          data: { settledAmountInr: result.settledAmountInr, settledAmountUsdt: result.settledAmountUsdt, reference: result.reference }
        };
        recordPartnerNotification(settleNotif);
        io.emit('partner_notification', { partnerId: agentId, notification: settleNotif });
        io.emit('agent_settled', {
          agentId,
          settledAmountInr: result.settledAmountInr,
          settledAmountUsdt: result.settledAmountUsdt,
          settledAt: result.settledAt
        });
        // 777 Messenger: Broadcast payout receipt to Agent's Settlement Information Desk
        try {
          broadcastSettlementDeskMessage(agentId, result);
        } catch (e) {
          console.error('[777 Messenger] Error broadcasting settlement message:', e.message);
        }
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
    const settleNotif = {
      id: `wd_settle_${agentId}_${Date.now()}`,
      partnerId: agentId,
      type: 'payout_settled',
      title: 'Weekly Commission Settled! 💰',
      body: `Commission settlement of ₹${(result.settledAmountInr || 0).toLocaleString('en-IN')} (${result.settledAmountUsdt || 0} USDT) completed to your registered bank account.`,
      timestamp: result.settledAt || new Date().toISOString(),
      data: { settledAmountInr: result.settledAmountInr, settledAmountUsdt: result.settledAmountUsdt, reference: result.reference }
    };
    recordPartnerNotification(settleNotif);
    io.emit('partner_notification', { partnerId: agentId, notification: settleNotif });
    io.emit('agent_settled', {
      agentId,
      settledAmountInr: result.settledAmountInr,
      settledAmountUsdt: result.settledAmountUsdt,
      settledAt: result.settledAt
    });
    // 777 Messenger: Broadcast payout receipt to Agent's Settlement Information Desk
    try {
      broadcastSettlementDeskMessage(agentId, result);
    } catch (e) {
      console.error('[777 Messenger] Error broadcasting settlement message:', e.message);
    }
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

// Admin Update Deposit Status (Verify, Approve, Reject, Pay)
app.put('/api/admin/deposits/:id/status', async (req, res) => {
  try {
    const { id } = req.params;
    const { status, notes } = req.body;
    const updated = await db.updateDepositStatus(id, status, {
      notes,
      adminEmail: req.userEmail || 'Super Admin'
    });

    // Real-time notification to all connected portals & apps
    io.emit('deposit_status_updated', updated);
    io.emit('deposit_updated', updated);
    if (updated.partnerId) {
      const isApproved = status === 'approved' || status === 'paid';
      const isRejected = status === 'rejected';
      const notif = {
        id: `tx_${updated.id}_${status}`,
        partnerId: updated.partnerId,
        type: isApproved ? 'deposit_approved' : (isRejected ? 'deposit_rejected' : 'deposit_verified'),
        title: isApproved
          ? 'Deposit Approved & Commission Credited! ✅'
          : (isRejected ? 'Deposit Rejected ❌' : 'Deposit Verified ⚡'),
        body: isApproved
          ? `Deposit of ${updated.amountUsdt} USDT was APPROVED! Commission added to your available balance.`
          : (isRejected
              ? `Deposit of ${updated.amountUsdt} USDT was REJECTED by Admin.`
              : `Deposit of ${updated.amountUsdt} USDT has been verified.`),
        timestamp: new Date().toISOString(),
        data: { txId: updated.id, status, amountUsdt: updated.amountUsdt }
      };
      recordPartnerNotification(notif);
      io.emit('partner_notification', { partnerId: updated.partnerId, notification: notif });
      io.emit('partner_commission_updated', { partnerId: updated.partnerId });
    }

    res.json({ success: true, deposit: updated });
  } catch (err) {
    console.error('[Admin Deposit Status Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Database Cleanup for Settled / Rejected Deposits
app.post('/api/admin/deposits/cleanup', async (req, res) => {
  try {
    const { days, statusFilter } = req.body;
    const result = await db.cleanupDeposits({ days, statusFilter });
    io.emit('deposits_cleaned', result);
    res.json(result);
  } catch (err) {
    console.error('[Admin Cleanup Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Update User KYC Status
app.put('/api/admin/users/:id/kyc', async (req, res) => {
  try {
    const { id } = req.params;
    const { status } = req.body;
    const updated = await db.updateUserKyc(id, status, req.userEmail || 'Super Admin');
    io.emit('kyc_updated', { userId: id, kycStatus: updated.kycStatus });
    res.json({ success: true, user: updated });
  } catch (err) {
    console.error('[Admin KYC Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin Unified Payouts Queue (Seller fiat disbursements + Partner withdrawals)
app.get('/api/admin/payouts', async (req, res) => {
  try {
    const payouts = await db.getAllPayouts();
    res.json(payouts);
  } catch (err) {
    console.error('[Admin Payouts Error]:', err);
    res.status(500).json({ error: err.message });
  }
});

// Admin Execute Payout (Save UTR / Screenshot & mark Paid)
app.post('/api/admin/payouts/:id/pay', upload.single('payoutScreenshot'), async (req, res) => {
  try {
    const { id } = req.params;
    const { payoutReference } = req.body;
    let payoutScreenshot = '';
    if (req.file) {
      payoutScreenshot = `/uploads/${req.file.filename}`;
    }

    const result = await db.executePayout(id, {
      payoutReference,
      payoutScreenshot,
      adminEmail: req.userEmail || 'Super Admin'
    });

    io.emit('payout_completed', { id, payoutReference, payoutScreenshot });
    res.json(result);
  } catch (err) {
    console.error('[Admin Payout Execution Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// Admin System Audit Logs
app.get('/api/admin/logs', (req, res) => {
  try {
    const logs = db.getSystemLogs();
    res.json(logs);
  } catch (err) {
    res.status(500).json({ error: err.message });
  }
});

// ========================================================
// --- Seller App Endpoints (USDT Sell, Trades & Bank) ---
// ========================================================

app.use(['/api/seller', '/seller'], requireRole('seller'));

// 1. Seller Dashboard (Transaction History & Live KYC status)
app.get(['/api/seller/dashboard', '/seller/dashboard'], async (req, res) => {
  try {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Seller ID is missing or token expired' });
    }
    const dashboard = await db.getSellerDashboard(userId);
    res.json(dashboard);
  } catch (err) {
    console.error('[Seller Dashboard Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 1b. Seller Notifications (Approved, Rejected, Verified status updates)
app.get(['/api/seller/notifications', '/seller/notifications'], async (req, res) => {
  try {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Seller ID is missing' });
    }
    const dashboard = await db.getSellerDashboard(userId);
    const notifications = [];
    const txList = dashboard.transactions || [];
    for (const tx of txList) {
      const st = (tx.status || '').toLowerCase();
      if (['approved', 'paid', 'verified', 'rejected'].includes(st)) {
        const isApproved = st === 'approved' || st === 'paid';
        const isRejected = st === 'rejected';
        const payoutInr = tx.payout?.amountInr || (tx.amountUsdt * (tx.rateLockedInr || 0));
        const refStr = tx.payout?.payoutReference ? ` (UTR: ${tx.payout.payoutReference})` : '';

        notifications.push({
          id: `tx_${tx.id}_${st}`,
          txId: tx.id,
          type: isApproved ? 'approved' : (isRejected ? 'rejected' : 'verified'),
          title: isApproved
            ? 'Deposit Approved (स्वीकृत) ✅'
            : isRejected
              ? 'Deposit Rejected (अस्वीकृत) ❌'
              : 'Deposit Verified (सत्यापित) ⚡',
          body: isApproved
            ? `Your deposit of ${tx.amountUsdt} USDT (${tx.network}) was APPROVED! Payout of ₹${payoutInr.toLocaleString('en-IN')}${refStr} is complete.`
            : isRejected
              ? `Your deposit of ${tx.amountUsdt} USDT (${tx.network}) was REJECTED by Admin. Please verify your TXID or contact support.`
              : `Your deposit of ${tx.amountUsdt} USDT (${tx.network}) has been verified on the blockchain. Payout is in progress.`,
          timestamp: tx.payout?.paidAt || tx.createdAt,
          amountUsdt: tx.amountUsdt,
          payoutInr: payoutInr,
          network: tx.network,
          utr: tx.payout?.payoutReference || '',
        });
      }
    }
    res.json({ success: true, notifications });
  } catch (err) {
    console.error('[Seller Notifications Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 2. Seller Submit Crypto Deposit (Lock Trade with TxHash)
app.post(['/api/seller/deposit', '/seller/deposit'], async (req, res) => {
  try {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Seller ID is missing' });
    }
    const { amountUsdt, network, txHash, payoutMode } = req.body;
    const deposit = await db.createDeposit({
      userId,
      amountUsdt: parseFloat(amountUsdt),
      network: network || 'TRC20',
      txHash,
      payoutMode
    });

    // Real-time broadcast to Admin and Partner
    io.emit('new_deposit', deposit);
    io.emit('deposit_created', deposit);
    if (deposit.partnerId) {
      const notif = {
        id: `tx_${deposit.id}_deposit`,
        partnerId: deposit.partnerId,
        type: 'deposit_created',
        title: 'Merchant USDT Deposit ⚡',
        body: `Referred merchant deposited ${deposit.amountUsdt} USDT (${deposit.network}). Awaiting verification.`,
        timestamp: deposit.createdAt || new Date().toISOString(),
        data: { txId: deposit.id, amountUsdt: deposit.amountUsdt, network: deposit.network }
      };
      recordPartnerNotification(notif);
      io.emit('partner_notification', { partnerId: deposit.partnerId, notification: notif });
      io.emit('partner_volume_updated', { partnerId: deposit.partnerId, deposit });
    }

    res.status(201).json({
      success: true,
      message: 'Deposit trade initiated successfully. Awaiting blockchain verification.',
      deposit
    });
  } catch (err) {
    console.error('[Seller Deposit Error]:', err);
    res.status(400).json({ success: false, error: err.message });
  }
});

// 3. Seller Get Saved Bank / UPI Payout Details
app.get(['/api/seller/payout-details', '/seller/payout-details'], async (req, res) => {
  try {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Seller ID is missing' });
    }
    const details = await db.getSellerPayoutDetails(userId);
    res.json({
      success: true,
      bankDetails: details,
      ...details
    });
  } catch (err) {
    console.error('[Seller Payout Details Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});

// 4. Seller Save / Update Bank Account & UPI Details
app.post(['/api/seller/payout-details', '/seller/payout-details'], upload.single('upiQr'), async (req, res) => {
  try {
    const userId = req.userId;
    if (!userId) {
      return res.status(401).json({ success: false, error: 'Unauthorized: Seller ID is missing' });
    }
    const { accountNumber, ifscCode, accountHolderName, bankName, upiId, password } = req.body;

    // Password Verification Guard for modifying bank details
    if (password) {
      const user = await db.getUserById(userId);
      const valid = !!user?.password && await bcrypt.compare(String(password), user.password);
      if (!valid) {
        return res.status(401).json({ success: false, error: 'Incorrect account password. Verification failed.' });
      }
    }

    let upiQrUrl = undefined;
    if (req.file) {
      upiQrUrl = `/uploads/${req.file.filename}`;
    }

    const updated = await db.updateSellerPayoutDetails(userId, {
      accountNumber: accountNumber || '',
      ifscCode: ifscCode || '',
      accountHolderName: accountHolderName || '',
      bankName: bankName || '',
      upiId: upiId || '',
      ...(upiQrUrl ? { upiQrUrl } : {})
    });

    res.json({
      success: true,
      message: 'Payout details saved successfully.',
      bankDetails: updated
    });
  } catch (err) {
    console.error('[Seller Save Payout Details Error]:', err);
    res.status(500).json({ success: false, error: err.message });
  }
});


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

// 777 Messenger Engine (Realtime Messaging & WebRTC Signaling)
initMessenger(app, io, db);

const PORT = process.env.PORT || 5001;

if (!process.env.VERCEL) {
  server.listen(PORT, async () => {
    console.log(`🚀 777 Gateway Backend listening on port ${PORT}`);
    console.log('⚡ Supabase database engine connected & ready.');
    await db.ensureAdminExists();

    tunnel.onUrlReady(async (activeUrl) => {
      try {
        await db.updateSettings({ publicPortalUrl: activeUrl });
        io.emit('portal_url_updated', { publicPortalUrl: activeUrl });
        console.log(`📡 Broadcasted live public portal URL: ${activeUrl}`);
      } catch (e) {
        console.warn('[Tunnel] Failed to update settings with active URL:', e.message);
      }
    });

    tunnel.start(PORT).catch((e) => {
      console.warn('[Tunnel] Auto-start notice:', e.message);
    });
  });
}

module.exports = app;
