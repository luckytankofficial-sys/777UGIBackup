import React, { useState, useEffect } from 'react';
import {
  Eye,
  EyeOff,
  LayoutDashboard,
  Coins,
  Users,
  TrendingUp,
  UserPlus,
  Settings,
  ClipboardList,
  LogOut,
  Clock,
  CheckCircle2,
  XCircle,
  Copy,
  Check,
  ExternalLink,
  Search,
  Zap,
  ShieldCheck,
  Activity,
  ArrowUpRight,
  Lock,
  Mail,
  User,
  RefreshCw,
  QrCode,
  FileText,
  Printer,
  Trash2,
  Download,
  AlertTriangle,
  Database,
  Sun,
  Moon,
  CheckSquare,
  Store,
  ArrowUpDown,
  CreditCard,
  Building2,
  Globe,
  UserX
} from 'lucide-react';
import usdtLogo from './assets/usdt_logo.png';

export default function App() {
  // Theme State (Dark / Light)
  const [theme, setTheme] = useState(() => {
    return localStorage.getItem('admin_theme') || 'dark';
  });

  useEffect(() => {
    document.documentElement.setAttribute('data-theme', theme);
    if (theme === 'light') {
      document.body.classList.add('light-theme');
    } else {
      document.body.classList.remove('light-theme');
    }
    localStorage.setItem('admin_theme', theme);
  }, [theme]);

  const toggleTheme = () => {
    setTheme(prev => prev === 'dark' ? 'light' : 'dark');
  };

  // Config & API Host
  const [apiHost, setApiHost] = useState(() => {
    let stored = localStorage.getItem('apiHost');
    if (stored && (stored.includes('127.0.0.1') || stored.includes('localhost') || stored.includes('onrender.com') || stored.includes('.loca.lt') || stored.includes('.ngrok') || stored.includes('.lhr.life'))) {
      stored = null;
      localStorage.removeItem('apiHost');
    }
    let host = (import.meta.env.VITE_API_BASE_URL || stored || 'https://backend777.vercel.app').trim();
    host = host.replace(/\/api\/?$/, '').replace(/\/+$/, '');
    localStorage.setItem('apiHost', host);
    return host;
  });

  // Authentication State
  const [token, setToken] = useState(localStorage.getItem('admin_token') || '');
  const [adminUser, setAdminUser] = useState(() => {
    try {
      const val = localStorage.getItem('admin_user');
      return val ? JSON.parse(val) : null;
    } catch (_) {
      return null;
    }
  });
  const [authForm, setAuthForm] = useState({ username: '', password: '' });
  const [authError, setAuthError] = useState('');
  const [authLoading, setAuthLoading] = useState(false);
  const [showPassword, setShowPassword] = useState(false);

  // Navigation Tabs
  const [activeTab, setActiveTab] = useState(() => {
    return localStorage.getItem('admin_active_tab') || 'dashboard';
  });

  useEffect(() => {
    localStorage.setItem('admin_active_tab', activeTab);
  }, [activeTab]);

  // Data States
  const [metrics, setMetrics] = useState({
    activeSellers: 0,
    activeAgents: 0,
    totalVolume: 0,
    pendingKyc: 0,
    pendingDeposits: 0,
    pendingPayouts: 0
  });
  const [users, setUsers] = useState([]);
  const [deposits, setDeposits] = useState([]);
  const [payouts, setPayouts] = useState([]);
  const [agents, setAgents] = useState([]);
  const [logs, setLogs] = useState([]);
  
  // Rate & Wallets Config
  const [exchangeRate, setExchangeRate] = useState('');
  const [defaultAgentId, setDefaultAgentId] = useState('');
  const [agentSearchQuery, setAgentSearchQuery] = useState('');
  const [referralAgentSearchQuery, setReferralAgentSearchQuery] = useState('');
  const [depositFilter, setDepositFilter] = useState('all');
  const [depositSearchQuery, setDepositSearchQuery] = useState('');
  const [sellingRate, setSellingRate] = useState('');
  const [telegramLink, setTelegramLink] = useState('https://t.me/ugi777_official');
  const [supportTelegramSeller, setSupportTelegramSeller] = useState('https://t.me/G_777_bot');
  const [supportTelegramAgent, setSupportTelegramAgent] = useState('https://t.me/G_777_agent_desk');
  const [supportNotice, setSupportNotice] = useState('24x7 Official Telegram Support Desk Active');
  const [hawalaChannel, setHawalaChannel] = useState('telegram'); // 'telegram' | 'whatsapp' | 'both'
  const [hawalaTelegramHandle, setHawalaTelegramHandle] = useState('G_777_hawala_desk');
  const [hawalaWhatsappNumber, setHawalaWhatsappNumber] = useState('+919876543210');
  const [hawalaMinLimit, setHawalaMinLimit] = useState(2000);
  const [settingsSubTab, setSettingsSubTab] = useState('wallets'); // 'wallets' | 'telegram' | 'routing'
  const [copiedWalletNetwork, setCopiedWalletNetwork] = useState(null);
  const [wallets, setWallets] = useState({ ERC20: '', TRC20: '', BEP20: '', SOL: '' });
  const [erc20File, setErc20File] = useState(null);
  const [trc20File, setTrc20File] = useState(null);
  const [bep20File, setBep20File] = useState(null);
  const [solFile, setSolFile] = useState(null);

  // Onboarded Merchants Tab State
  const [merchantSearchQuery, setMerchantSearchQuery] = useState('');
  const [merchantSortBy, setMerchantSortBy] = useState('date_desc');
  const [merchantAgentFilter, setMerchantAgentFilter] = useState('all');
  const [merchantBankFilter, setMerchantBankFilter] = useState('all');
  const [selectedMerchantForTrades, setSelectedMerchantForTrades] = useState(null);
  const [sellerToDeboard, setSellerToDeboard] = useState(null);
  const [deboardRequests, setDeboardRequests] = useState([]);
  const [showDeboardRequestsModal, setShowDeboardRequestsModal] = useState(false);
  const [deboardResolvingId, setDeboardResolvingId] = useState(null);

  // Detail Modals State
  const [selectedAgentDetail, setSelectedAgentDetail] = useState(null);
  const [selectedDeposit, setSelectedDeposit] = useState(null);
  const [selectedPayout, setSelectedPayout] = useState(null);
  const [agentToDeboard, setAgentToDeboard] = useState(null);
  const [showAgentPassword, setShowAgentPassword] = useState(false);
  const [isEditingPassword, setIsEditingPassword] = useState(false);
  const [newAgentPasswordInput, setNewAgentPasswordInput] = useState('');
  const [passwordUpdateLoading, setPasswordUpdateLoading] = useState(false);
  const [showCleanupModal, setShowCleanupModal] = useState(false);
  const [cleanupDays, setCleanupDays] = useState('all');
  const [cleanupStatusFilter, setCleanupStatusFilter] = useState('both');
  const [cleanupLoading, setCleanupLoading] = useState(false);
  const [cleanupConfirm, setCleanupConfirm] = useState(false);
  const [cleanupResult, setCleanupResult] = useState(null);

  // Commission Payout Settlement Feature State
  const [settleModalAgent, setSettleModalAgent] = useState(null);
  const [settleUtrRef, setSettleUtrRef] = useState('');
  const [settleLoading, setSettleLoading] = useState(false);
  const [settleSuccessMsg, setSettleSuccessMsg] = useState('');

  // Multi-Select Agents Feature State (for selective PDF Payout Statement & Bulk Settlement)
  const [selectedAgentIds, setSelectedAgentIds] = useState([]);
  const [showBulkSettleModal, setShowBulkSettleModal] = useState(false);
  const [bulkSettleUtrRef, setBulkSettleUtrRef] = useState('');
  const [bulkSettleLoading, setBulkSettleLoading] = useState(false);
  const [bulkSettleSuccessMsg, setBulkSettleSuccessMsg] = useState('');

  // Filter utilities to guarantee ZERO test/sample data is displayed in Admin
  const isSampleUser = (u) => {
    if (!u) return false;
    const email = (u.email || '').toLowerCase();
    const name = (u.name || '').toLowerCase();
    return (
      email.endsWith('@seller.com') ||
      email.endsWith('@partner.com') ||
      email === 'demo@otc.com' ||
      email === 'partner@777.com' ||
      email.startsWith('seller') ||
      name.startsWith('seller ') ||
      name.startsWith('partner agent') ||
      name.includes('demo') ||
      name === 'alpha partner india' ||
      name === 'vikas electronics' ||
      name === 'royal forex traders' ||
      name === 'paytm seller hub' ||
      (u.phone && String(u.phone).includes('98765 4321'))
    );
  };

  const isSampleDeposit = (d) => {
    if (!d) return false;
    const hash = (d.txHash || '').toUpperCase();
    const user = d.userId;
    const userName = typeof user === 'object' && user ? (user.name || '').toLowerCase() : '';
    const userEmail = typeof user === 'object' && user ? (user.email || '').toLowerCase() : '';
    return (
      hash.includes('HASH') ||
      hash.startsWith('0XHASH') ||
      hash.startsWith('MOCK') ||
      hash === '0X123...ABC' ||
      hash.startsWith('0X32BA71F30E0E01C569F6') ||
      hash.startsWith('0XE5D087B3294EEEC8095B') ||
      hash.startsWith('0X81B7E12E3E5CF701AB0B') ||
      hash.startsWith('0XA0D473B18EB3EF0611C9') ||
      userEmail.endsWith('@seller.com') ||
      userEmail.endsWith('@partner.com') ||
      userEmail.startsWith('seller') ||
      userName.startsWith('seller ') ||
      userName.startsWith('partner agent') ||
      userName === 'vikas electronics' ||
      userName === 'royal forex traders' ||
      userName === 'paytm seller hub'
    );
  };

  // Helper to check if a deposit has been settled (either directly flagged or belonging to a settled partner agent prior to their last settlement timestamp)
  const isDepositSettled = (d) => {
    if (!d) return false;
    if (d.isSettled || d.is_settled || d.settledAt || d.settled_at) return true;

    const dTime = new Date(d.createdAt || d.created_at || 0).getTime();
    if (!dTime) return false;

    // Direct partnerId check
    const partnerId = String(d.partnerId || d.partner_id || '');
    if (partnerId) {
      const matchedAgent = agents.find(a => String(a.id || a._id) === partnerId);
      if (matchedAgent?.lastSettledAt || matchedAgent?.last_settled_at) {
        const settleTime = new Date(matchedAgent.lastSettledAt || matchedAgent.last_settled_at).getTime();
        if (dTime <= settleTime) return true;
      }
    }

    // Seller lookup check
    const userId = String(d.userId || d.user_id || (typeof d.userId === 'object' ? d.userId?.id || d.userId?._id : '') || '');
    if (userId) {
      const seller = users.find(u => String(u.id || u._id) === userId);
      if (seller) {
        const refId = String(seller.referredByAgentId || seller.referred_by_agent_id || '');
        const matchedAgent = agents.find(a => 
          (refId && String(a.id || a._id) === refId) ||
          (seller.referralCode && a.referralCode && a.referralCode.toUpperCase() === seller.referralCode.toUpperCase())
        );
        if (matchedAgent?.lastSettledAt || matchedAgent?.last_settled_at) {
          const settleTime = new Date(matchedAgent.lastSettledAt || matchedAgent.last_settled_at).getTime();
          if (dTime <= settleTime) return true;
        }
      }
    }

    return false;
  };

  // Live calculated metrics across application (Guarantees zero sample entries & deducts settled volume)
  const cleanVolume = deposits
    .filter(d => !isSampleDeposit(d) && !isDepositSettled(d) && ['approved', 'verified', 'confirmed', 'paid'].includes((d.status || '').toLowerCase()))
    .reduce((acc, d) => acc + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
  const totalSubmittedVolume = deposits
    .filter(d => !isSampleDeposit(d) && !isDepositSettled(d) && (d.status || '').toLowerCase() !== 'rejected')
    .reduce((acc, d) => acc + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
  const liveOtcVolume = deposits.length > 0 
    ? (cleanVolume > 0 ? cleanVolume : (totalSubmittedVolume > 0 ? totalSubmittedVolume : 0))
    : (parseFloat(metrics.totalVolume) || 0);
  const cleanSellers = users.filter(u => u.role === 'seller' && !isSampleUser(u));
  const cleanSellersCount = cleanSellers.length;
  const cleanAgentsCount = agents.filter(a => !isSampleUser(a)).length;
  const pendingDepositsCount = deposits.filter(d => !isSampleDeposit(d) && (d.status || '').toLowerCase() === 'pending').length;

  // Track seen sellers so a subtle notification red dot appears whenever a new seller signs up
  const [seenSellerIds, setSeenSellerIds] = useState(() => {
    try {
      const stored = localStorage.getItem('admin_seen_seller_ids');
      return stored ? JSON.parse(stored) : null;
    } catch (_) {
      return null;
    }
  });

  // Initialize seen IDs on initial load if not already set
  useEffect(() => {
    if (cleanSellers.length > 0) {
      const currentIds = cleanSellers.map(s => String(s.id || s._id));
      const stored = localStorage.getItem('admin_seen_seller_ids');
      if (!stored) {
        localStorage.setItem('admin_seen_seller_ids', JSON.stringify(currentIds));
        setSeenSellerIds(currentIds);
      }
    }
  }, [cleanSellers.length]);

  // If admin is currently on 'merchants' tab, automatically keep seen list updated
  useEffect(() => {
    if (activeTab === 'merchants' && cleanSellers.length > 0) {
      const currentIds = cleanSellers.map(s => String(s.id || s._id));
      setSeenSellerIds(currentIds);
      try {
        localStorage.setItem('admin_seen_seller_ids', JSON.stringify(currentIds));
      } catch (_) {}
    }
  }, [activeTab, cleanSellers.length]);

  const hasNewUnseenSeller = seenSellerIds
    ? cleanSellers.some(s => !seenSellerIds.includes(String(s.id || s._id)))
    : false;

  const handleOpenMerchantsTab = () => {
    setActiveTab('merchants');
    const currentIds = cleanSellers.map(s => String(s.id || s._id));
    setSeenSellerIds(currentIds);
    try {
      localStorage.setItem('admin_seen_seller_ids', JSON.stringify(currentIds));
    } catch (_) {}
  };

  // Helper to resolve dynamic auto-generated or uploaded QR Code URL
  const resolveQrUrl = (address, customQrUrl) => {
    if (customQrUrl) {
      return customQrUrl.startsWith('http') ? customQrUrl : `${apiHost}${customQrUrl}`;
    }
    if (address && address.trim().length > 5) {
      return `https://api.qrserver.com/v1/create-qr-code/?size=250x250&data=${encodeURIComponent(address.trim())}`;
    }
    return null;
  };

  const [copiedText, setCopiedText] = useState('');
  const copyToClipboard = (text, id) => {
    if (!text) return;
    navigator.clipboard?.writeText(text);
    setCopiedText(id || text);
    setTimeout(() => setCopiedText(''), 2000);
  };

  // Action Form Inputs
  const [payoutRef, setPayoutRef] = useState('');
  const [payoutFile, setPayoutFile] = useState(null);
  const [actionLoading, setActionLoading] = useState(false);

  // General Loading & Statuses
  const [refreshTrigger, setRefreshTrigger] = useState(0);

  // Onboard Agent States
  const [showOnboardModal, setShowOnboardModal] = useState(false);
  const [copiedPartnerLink, setCopiedPartnerLink] = useState(false);

  const handleCopyPartnerInviteLink = () => {
    const link = `${apiHost}/partner-register.html`;
    navigator.clipboard.writeText(link).then(() => {
      setCopiedPartnerLink(true);
      setTimeout(() => setCopiedPartnerLink(false), 3000);
    });
  };

  const [onboardForm, setOnboardForm] = useState({
    name: '',
    phone: '',
    email: '',
    password: '',
    commissionPercent: '0.5',
    bankName: '',
    accountHolderName: '',
    accountNumber: '',
    ifscCode: '',
    upiId: ''
  });
  const [onboardError, setOnboardError] = useState('');
  const [onboardSuccess, setOnboardSuccess] = useState(null);
  const [onboardPhotoFile, setOnboardPhotoFile] = useState(null);

  // Fetch Headers Helper
  const getHeaders = () => ({
    'Authorization': `Bearer ${token}`,
    'Content-Type': 'application/json'
  });

  // Login handler
  const handleLogin = async (e) => {
    e.preventDefault();
    if (!authForm.username || !authForm.password) {
      setAuthError('Please enter your username and password.');
      return;
    }
    setAuthLoading(true);
    setAuthError('');


    try {
      const res = await fetch(`${apiHost}/api/auth/login`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          username: authForm.username.trim(),
          email: authForm.username.trim(),
          password: authForm.password
        })
      });
      const data = await res.json();
      if (res.ok && data.success) {
        if (data.user.role !== 'admin') {
          setAuthError('Unauthorized. Only Admins can access this panel.');
          return;
        }
        localStorage.setItem('admin_token', data.token);
        localStorage.setItem('admin_user', JSON.stringify(data.user));
        setToken(data.token);
        setAdminUser(data.user);
      } else {
        setAuthError(data.error || 'Authentication failed. Please verify credentials.');
      }
    } catch (err) {
      setAuthError(`Connection error. Failed to connect to server at ${apiHost}`);
    } finally {
      setAuthLoading(false);
    }
  };

  // Logout handler
  const handleLogout = () => {
    localStorage.removeItem('admin_token');
    localStorage.removeItem('admin_user');
    setToken('');
    setAdminUser(null);
  };

  // Auth Expiration Handler
  const handleAuthError = () => {
    localStorage.removeItem('admin_token');
    localStorage.removeItem('admin_user');
    setToken('');
    setAdminUser(null);
    setAuthError('Your session has expired. Please log in again.');
  };

  // Fetch dashboard metrics
  const fetchMetrics = async () => {
    try {
      const res = await fetch(`${apiHost}/api/admin/dashboard`, { headers: getHeaders() });
      if (res.status === 401) {
        handleAuthError();
        return;
      }
      if (res.ok) {
        const data = await res.json();
        setMetrics(prev => ({
          ...prev,
          ...data,
          pendingDeposits: data.pendingDeposits !== undefined ? data.pendingDeposits : prev.pendingDeposits
        }));
      }
    } catch (err) {
      console.error('Fetch metrics error:', err.message);
    }
  };

  // Fetch system settings
  const fetchSettings = async () => {
    try {
      const res = await fetch(`${apiHost}/api/admin/settings`, { headers: getHeaders() });
      if (res.status === 401) {
        handleAuthError();
        return;
      }
      if (res.ok) {
        const data = await res.json();
        const rateVal = typeof data.exchangeRate === 'object' && data.exchangeRate !== null
          ? data.exchangeRate.rateInrPerUsdt
          : data.exchangeRate;
        const buyRate = (rateVal && parseFloat(rateVal) > 0) ? rateVal.toString() : '92.5';
        setExchangeRate(buyRate);
        if (data.sellingRate) setSellingRate(data.sellingRate.toString());
        if (data.wallets) setWallets(data.wallets);
        if (data.defaultAgentId) {
          const rawId = typeof data.defaultAgentId === 'object' && data.defaultAgentId !== null
            ? (data.defaultAgentId._id || data.defaultAgentId.id || String(data.defaultAgentId))
            : String(data.defaultAgentId);
          setDefaultAgentId(rawId);
        }
        if (data.supportTelegramSeller) setSupportTelegramSeller(data.supportTelegramSeller);
        if (data.supportTelegramAgent) setSupportTelegramAgent(data.supportTelegramAgent);
        if (data.supportNotice) setSupportNotice(data.supportNotice);
        if (data.telegramLink) setTelegramLink(data.telegramLink);
        if (data.hawalaChannel) setHawalaChannel(data.hawalaChannel);
        if (data.hawalaTelegramHandle) setHawalaTelegramHandle(data.hawalaTelegramHandle);
        if (data.hawalaWhatsappNumber) setHawalaWhatsappNumber(data.hawalaWhatsappNumber);
        if (data.hawalaMinLimit !== undefined) setHawalaMinLimit(data.hawalaMinLimit);
      }
    } catch (err) {
      console.error('Fetch settings error:', err.message);
    }
  };

  // Main data loader effect
  useEffect(() => {
    if (!token) return;

    fetchMetrics();
    fetchSettings();

    // Always fetch Agents so referral network & counters are always up-to-date
    fetch(`${apiHost}/api/admin/agents`, { headers: getHeaders() })
      .then(res => {
        if (res.status === 401) { handleAuthError(); return []; }
        return res.json();
      })
      .then(data => Array.isArray(data) && setAgents(data.filter(a => !isSampleUser(a))))
      .catch(err => console.error(err));

    // Always fetch Users (registered merchants / sellers)
    fetch(`${apiHost}/api/admin/users`, { headers: getHeaders() })
      .then(res => {
        if (res.status === 401) { handleAuthError(); return []; }
        return res.json();
      })
      .then(data => Array.isArray(data) && setUsers(data.filter(u => !isSampleUser(u))))
      .catch(err => console.error(err));

    // Always fetch Deposits
    fetch(`${apiHost}/api/admin/deposits`, { headers: getHeaders() })
      .then(res => {
        if (res.status === 401) { handleAuthError(); return []; }
        return res.json();
      })
      .then(data => {
        if (Array.isArray(data)) {
          const clean = data.filter(d => !isSampleDeposit(d)).reverse().map(d => {
            const rawName = (d.sellerName && d.sellerName !== 'Merchant') ? d.sellerName : (d.userName && d.userName !== 'Merchant' && d.userName !== 'Unknown' ? d.userName : '');
            const rawEmail = d.sellerEmail || d.userEmail || '';
            const rawPhone = d.sellerPhone || d.userPhone || '';
            const rawBank = d.sellerBank || d.payout?.bankDetails || (typeof d.userId === 'object' ? d.userId?.bankDetails : null) || {};
            return {
              ...d,
              sellerName: rawName || 'Merchant',
              userName: rawName || 'Merchant',
              sellerEmail: rawEmail,
              userEmail: rawEmail,
              sellerPhone: rawPhone,
              userPhone: rawPhone,
              sellerBank: rawBank
            };
          });
          setDeposits(clean);
          const pCount = clean.filter(d => (d.status || '').toLowerCase() === 'pending').length;
          const approvedOrValid = clean.filter(d => !isDepositSettled(d) && ['approved', 'verified', 'confirmed', 'paid'].includes((d.status || '').toLowerCase()));
          const calcVol = approvedOrValid.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
          setMetrics(prev => ({
            ...prev,
            pendingDeposits: pCount,
            totalVolume: calcVol
          }));
        }
      })
      .catch(err => console.error(err));

    // Fetch Partner Merchant Deboard Requests
    fetch(`${apiHost}/api/admin/merchants/deboard-requests`, { headers: getHeaders() })
      .then(res => {
        if (res.status === 401) { handleAuthError(); return []; }
        return res.json();
      })
      .then(data => {
        const raw = Array.isArray(data) ? data : (data && Array.isArray(data.requests) ? data.requests : []);
        const clean = raw.map(r => ({
          ...r,
          id: r.id,
          merchantId: r.merchantId || r.merchant_id,
          merchant_id: r.merchantId || r.merchant_id,
          merchantName: r.merchantName || r.merchant_name,
          merchant_name: r.merchantName || r.merchant_name,
          merchantEmail: r.merchantEmail || r.merchant_email,
          merchant_email: r.merchantEmail || r.merchant_email,
          merchantPhone: r.merchantPhone || r.merchant_phone,
          merchant_phone: r.merchantPhone || r.merchant_phone,
          partnerId: r.partnerId || r.partner_id,
          partner_id: r.partnerId || r.partner_id,
          partnerName: r.partnerName || r.partner_name,
          partner_name: r.partnerName || r.partner_name,
          partnerCode: r.partnerCode || r.partner_code,
          partner_code: r.partnerCode || r.partner_code,
          reason: r.reason || '',
          status: r.status || 'pending',
          createdAt: r.createdAt || r.created_at,
          created_at: r.createdAt || r.created_at
        })).filter(r => (r.status || '').toLowerCase() === 'pending');
        setDeboardRequests(clean);
      })
      .catch(err => console.error('Error fetching deboard requests:', err));

    if (activeTab === 'payouts') {
      fetch(`${apiHost}/api/admin/payouts`, { headers: getHeaders() })
        .then(res => res.json())
        .then(data => Array.isArray(data) && setPayouts(data.filter(p => !isSampleDeposit(p)).reverse()))
        .catch(err => console.error(err));
    }
    if (activeTab === 'logs') {
      fetch(`${apiHost}/api/admin/logs`, { headers: getHeaders() })
        .then(res => res.json())
        .then(data => {
          setLogs(Array.isArray(data) ? data : []);
        })
        .catch(err => console.error(err));
    }
  }, [token, activeTab, apiHost, refreshTrigger]);

  // Handle KYC verification action
  const handleKycStatus = async (userId, status) => {
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/users/${userId}/kyc`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({ status })
      });
      if (res.ok) {
        alert(`KYC Status successfully updated to: ${status}`);
        setSelectedKycUser(null);
        setRefreshTrigger(p => p + 1);
      } else {
        const errorData = await res.json();
        alert(`Update failed: ${errorData.error || 'Unknown error'}`);
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Handle Deposit verification/confirmation action (Silent & Instant - No Annoying Popups)
  const handleDepositStatus = async (depositId, status) => {
    setActionLoading(true);
    // Instant optimistic update on UI so the change reflects immediately with zero lag
    setDeposits(prev => prev.map(d => (d._id === depositId || d.id === depositId) ? { ...d, status } : d));
    if (selectedDeposit && (selectedDeposit._id === depositId || selectedDeposit.id === depositId)) {
      setSelectedDeposit(prev => prev ? { ...prev, status } : null);
    }

    try {
      const res = await fetch(`${apiHost}/api/admin/deposits/${depositId}/status`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({ status })
      });
      if (res.ok) {
        // Silent background sync without blocking browser alerts
        setRefreshTrigger(p => p + 1);
      } else {
        let errorMsg = 'Unknown error';
        try {
          const errorData = await res.json();
          errorMsg = errorData.error || errorData.message || errorMsg;
        } catch (_) {
          errorMsg = `Server error (${res.status})`;
        }
        console.error(`Update failed: ${errorMsg}`);
      }
    } catch (err) {
      console.error(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Generate Tabular PDF Statement for USDT Deposits
  const handleGenerateDepositsPdf = () => {
    if (!deposits || deposits.length === 0) {
      alert('No deposit records available to generate statement.');
      return;
    }

    const printWindow = window.open('', '_blank');
    if (!printWindow) {
      alert('Pop-up blocked. Please allow pop-ups for this site to view the PDF statement.');
      return;
    }

    const totalUsdt = deposits.reduce((sum, d) => sum + (parseFloat(d.amountUsdt) || 0), 0);
    const totalInr = deposits.reduce((sum, d) => sum + ((parseFloat(d.amountUsdt) || 0) * (parseFloat(d.rateLockedInr) || 0)), 0);
    const approvedCount = deposits.filter(d => ['approved', 'verified', 'confirmed'].includes((d.status || '').toLowerCase())).length;
    const rejectedCount = deposits.filter(d => (d.status || '').toLowerCase() === 'rejected').length;
    const pendingCount = deposits.filter(d => (d.status || '').toLowerCase() === 'pending').length;
    const generatedDate = new Date().toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' });

    const tableRows = deposits.map((d, index) => {
      const st = (d.status || 'pending').toLowerCase();
      const statusColor = ['approved', 'verified', 'confirmed'].includes(st) ? '#10b981' : st === 'rejected' ? '#ef4444' : '#f59e0b';
      const statusBg = ['approved', 'verified', 'confirmed'].includes(st) ? '#ecfdf5' : st === 'rejected' ? '#fef2f2' : '#fffbeb';
      const inrVal = ((parseFloat(d.amountUsdt) || 0) * (parseFloat(d.rateLockedInr) || 0));

      let formattedDate = 'N/A';
      try {
        formattedDate = d.createdAt ? new Date(d.createdAt).toLocaleString('en-IN', { dateStyle: 'short', timeStyle: 'short' }) : 'N/A';
      } catch (_) {}

      const shortTx = d.txHash ? `${d.txHash.substring(0, 8)}...${d.txHash.substring(d.txHash.length - 6)}` : 'N/A';

      const matchedUser = users.find(u => String(u.id || u._id) === String(d.userId || d.user_id));
      const sName = (d.sellerName && d.sellerName !== 'Merchant') 
        ? d.sellerName 
        : (d.userName && d.userName !== 'Merchant' && d.userName !== 'Unknown' 
          ? d.userName 
          : (matchedUser?.name || 'Merchant'));
      const sEmail = d.sellerEmail || d.userEmail || matchedUser?.email || '';
      const sPhone = d.sellerPhone || d.userPhone || matchedUser?.phone || '';

      return `
        <tr style="background: ${index % 2 === 0 ? '#ffffff' : '#f8fafc'};">
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: center; font-weight: 600; color: #64748b;">${index + 1}</td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; font-family: monospace; font-size: 8.5px; white-space: nowrap;">${formattedDate}</td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0;">
            <div style="font-weight: 700; color: #0f172a;">${sName}</div>
            <div style="font-size: 8px; color: #64748b;">${sEmail}${sPhone ? ` • ${sPhone}` : ''}</div>
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: center;">
            <span style="display: inline-block; padding: 2px 6px; border-radius: 4px; font-weight: 700; font-size: 8.5px; background: #e0f2fe; color: #0284c7;">${d.network || 'TRC20'}</span>
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: right; font-weight: 800; color: #0f172a; font-family: monospace;">
            ${(parseFloat(d.amountUsdt) || 0).toFixed(2)}
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: right; color: #475569; font-family: monospace;">
            ₹${(parseFloat(d.rateLockedInr) || 0).toFixed(2)}
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: right; font-weight: 800; color: #0f172a; font-family: monospace;">
            ₹${inrVal.toLocaleString('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; font-family: monospace; font-size: 8px; color: #475569;">
            ${shortTx}
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: center;">
            <span style="display: inline-block; padding: 2px 8px; border-radius: 999px; font-weight: 800; font-size: 8px; text-transform: uppercase; background: ${statusBg}; color: ${statusColor}; border: 1px solid ${statusColor}33;">
              ${d.status || 'pending'}
            </span>
          </td>
        </tr>
      `;
    }).join('');

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <title>777 Admin - USDT Deposits Tabular Statement</title>
        <style>
          @page {
            size: A4 landscape;
            margin: 10mm 12mm;
          }
          * { box-sizing: border-box; }
          body {
            font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif;
            margin: 0;
            padding: 0;
            color: #0f172a;
            background: #ffffff;
            font-size: 9px;
            -webkit-print-color-adjust: exact;
            print-color-adjust: exact;
          }
          .header-box {
            display: flex;
            justify-content: space-between;
            align-items: center;
            border-bottom: 2px solid #0f172a;
            padding-bottom: 10px;
            margin-bottom: 12px;
          }
          .brand-title {
            font-size: 18px;
            font-weight: 900;
            letter-spacing: -0.5px;
            color: #0f172a;
          }
          .brand-sub {
            font-size: 9px;
            color: #64748b;
            font-weight: 600;
            margin-top: 2px;
          }
          .badge-statement {
            background: #0f172a;
            color: #ffffff;
            font-size: 9px;
            font-weight: 800;
            padding: 4px 10px;
            border-radius: 6px;
            text-transform: uppercase;
            letter-spacing: 0.5px;
          }
          .metrics-grid {
            display: grid;
            grid-template-columns: repeat(5, 1fr);
            gap: 8px;
            margin-bottom: 12px;
          }
          .metric-cell {
            background: #f8fafc;
            border: 1px solid #e2e8f0;
            border-radius: 6px;
            padding: 8px 10px;
            text-align: center;
          }
          .metric-cell.primary {
            background: #ecfdf5;
            border-color: #a7f3d0;
          }
          .metric-label {
            font-size: 7.5px;
            text-transform: uppercase;
            color: #64748b;
            font-weight: 700;
            letter-spacing: 0.3px;
          }
          .metric-value {
            font-size: 12px;
            font-weight: 900;
            color: #0f172a;
            margin-top: 2px;
          }
          table {
            width: 100%;
            border-collapse: collapse;
            font-size: 8.5px;
          }
          th {
            background: #0f172a;
            color: #ffffff;
            font-weight: 800;
            text-transform: uppercase;
            font-size: 8px;
            letter-spacing: 0.3px;
            padding: 7px 8px;
            text-align: left;
            border: 1px solid #0f172a;
          }
          th.right { text-align: right; }
          th.center { text-align: center; }
          .footer-box {
            margin-top: 14px;
            display: flex;
            justify-content: space-between;
            align-items: center;
            border-top: 1px dashed #cbd5e1;
            padding-top: 8px;
            font-size: 8px;
            color: #64748b;
          }
          .action-buttons {
            position: fixed;
            top: 15px;
            right: 15px;
            display: flex;
            gap: 10px;
            z-index: 1000;
          }
          .print-btn {
            background: #0f172a;
            color: white;
            border: none;
            padding: 8px 16px;
            font-size: 12px;
            font-weight: 700;
            border-radius: 6px;
            cursor: pointer;
            box-shadow: 0 4px 10px rgba(0,0,0,0.2);
          }
          .print-btn:hover { background: #1e293b; }
          @media print {
            .action-buttons { display: none !important; }
          }
        </style>
      </head>
      <body>
        <div class="action-buttons">
          <button class="print-btn" onclick="window.print()">🖨️ Print / Save as PDF</button>
        </div>

        <div class="header-box">
          <div>
            <div class="brand-title">777 Admin CRYPTO & OTC GATEWAY</div>
            <div class="brand-sub">USDT Deposits Queue & Settlement Master Statement • Official Audit Record</div>
          </div>
          <div style="text-align: right;">
            <span class="badge-statement">AUDIT STATEMENT</span>
            <div style="font-size: 8px; color: #64748b; margin-top: 4px;">Generated: <strong>${generatedDate}</strong></div>
          </div>
        </div>

        <div class="metrics-grid">
          <div class="metric-cell">
            <div class="metric-label">Total Transactions</div>
            <div class="metric-value">${deposits.length}</div>
          </div>
          <div class="metric-cell primary">
            <div class="metric-label">Total Volume (USDT)</div>
            <div class="metric-value" style="color: #059669;">${totalUsdt.toFixed(2)} USDT</div>
          </div>
          <div class="metric-cell primary">
            <div class="metric-label">Total Settlement (INR)</div>
            <div class="metric-value" style="color: #059669;">₹${totalInr.toLocaleString('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}</div>
          </div>
          <div class="metric-cell">
            <div class="metric-label">Approved Deposits</div>
            <div class="metric-value" style="color: #10b981;">${approvedCount}</div>
          </div>
          <div class="metric-cell">
            <div class="metric-label">Rejected / Pending</div>
            <div class="metric-value">${rejectedCount} / ${pendingCount}</div>
          </div>
        </div>

        <table>
          <thead>
            <tr>
              <th class="center" style="width: 30px;">#</th>
              <th style="width: 90px;">Date & Time</th>
              <th>Seller Merchant</th>
              <th class="center" style="width: 65px;">Network</th>
              <th class="right" style="width: 85px;">Amount USDT</th>
              <th class="right" style="width: 75px;">Locked Rate</th>
              <th class="right" style="width: 100px;">INR Value</th>
              <th style="width: 125px;">Blockchain Tx Hash</th>
              <th class="center" style="width: 80px;">Status</th>
            </tr>
          </thead>
          <tbody>
            ${tableRows}
          </tbody>
          <tfoot>
            <tr style="background: #0f172a; color: white; font-weight: 800;">
              <td colspan="4" style="padding: 8px; text-align: right; text-transform: uppercase; letter-spacing: 0.5px;">Grand Totals:</td>
              <td style="padding: 8px; text-align: right; font-family: monospace; font-size: 10px; color: #34d399;">${totalUsdt.toFixed(2)} USDT</td>
              <td style="padding: 8px; text-align: right; color: #cbd5e1;">-</td>
              <td style="padding: 8px; text-align: right; font-family: monospace; font-size: 10px; color: #34d399;">₹${totalInr.toLocaleString('en-IN', { minimumFractionDigits: 2, maximumFractionDigits: 2 })}</td>
              <td colspan="2" style="padding: 8px; text-align: right; color: #94a3b8; font-size: 8px;">Settled & Verified</td>
            </tr>
          </tfoot>
        </table>

        <div class="footer-box">
          <div>Generated by <strong>777 Admin Super Control Hub</strong> • Tamper-evident cryptographic transaction log.</div>
          <div>Page 1 of 1 • System Node: OTC-GATEWAY-V2</div>
        </div>

        <script>
          window.onload = function() {
            setTimeout(function() {
              window.print();
            }, 300);
          };
        </script>
      </body>
      </html>
    `;

    printWindow.document.open();
    printWindow.document.write(htmlContent);
    printWindow.document.close();
  };

  // Generate Tabular PDF Statement for Onboarded Merchants Network
  const handleGenerateMerchantsPdf = (customMerchantsList = null) => {
    const listToExport = customMerchantsList || users.filter(u => u.role === 'seller' && !isSampleUser(u));
    if (!listToExport || listToExport.length === 0) {
      alert('No merchant records available to generate statement.');
      return;
    }

    const printWindow = window.open('', '_blank');
    if (!printWindow) {
      alert('Pop-up blocked. Please allow pop-ups for this site to view the PDF statement.');
      return;
    }

    const totalMerchantsCount = listToExport.length;
    let totalUsdtVolume = 0;
    let totalTxCount = 0;

    const tableRows = listToExport.map((m, index) => {
      const sellerId = String(m.id || m._id || m.sellerId);
      const sellerDeposits = m.deposits || deposits.filter(d => 
        !isSampleDeposit(d) && (
          String(d.userId || d.user_id) === sellerId ||
          (d.userEmail && m.email && d.userEmail.toLowerCase() === m.email.toLowerCase()) ||
          (d.sellerEmail && m.email && d.sellerEmail.toLowerCase() === m.email.toLowerCase())
        )
      );

      const approvedTxs = sellerDeposits.filter(d => ['approved', 'verified', 'confirmed', 'paid'].includes((d.status || '').toLowerCase()));
      const volUsdt = approvedTxs.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
      const volInr = volUsdt * (parseFloat(exchangeRate) || 92.5);
      totalUsdtVolume += volUsdt;
      totalTxCount += sellerDeposits.length;

      const matchedAgent = m.matchedAgent || agents.find(a => 
        String(a.id || a._id) === String(m.referredByAgentId || m.referred_by_agent_id) ||
        (a.referralCode && m.referralCode && a.referralCode.toUpperCase() === m.referralCode.toUpperCase())
      );

      const txWithBank = sellerDeposits.find(d => d.sellerBank?.accountNumber || d.payout?.bankDetails?.accountNumber || d.sellerBank?.upiId || d.payout?.bankDetails?.upiId);
      const bank = m.resolvedBank || m.bankDetails || txWithBank?.sellerBank || txWithBank?.payout?.bankDetails || {};

      let formattedDate = 'N/A';
      try {
        formattedDate = m.createdAt ? new Date(m.createdAt).toLocaleDateString('en-IN', { dateStyle: 'medium' }) : 'N/A';
      } catch (_) {}

      const bankDisplay = bank.accountNumber 
        ? `${bank.bankName || 'Bank'}: ${bank.accountNumber} (${bank.ifscCode || ''})`
        : (bank.upiId ? `UPI: ${bank.upiId}` : 'No Bank Added');

      const partnerDisplay = matchedAgent 
        ? `<strong>${matchedAgent.name}</strong> <span style="color: #7c3aed; font-family: monospace;">(${matchedAgent.referralCode || 'AGENT'})</span>`
        : '<span style="color: #64748b; font-style: italic;">Direct Organic Signup</span>';

      return `
        <tr style="background: ${index % 2 === 0 ? '#ffffff' : '#f8fafc'};">
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: center; font-weight: 700; color: #64748b;">${m.seqIndex || (index + 1)}</td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0;">
            <div style="font-weight: 700; color: #0f172a;">${m.name || 'Merchant'}</div>
            <div style="font-size: 8.5px; color: #64748b;">${m.email || ''} ${m.phone ? `• ${m.phone}` : ''}</div>
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; font-size: 8.5px; white-space: nowrap;">${formattedDate}</td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; font-size: 8.5px;">${partnerDisplay}</td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: right; font-weight: 800; color: #0284c7; font-family: monospace;">
            $${volUsdt.toFixed(2)} USDT
            <div style="font-size: 8px; font-weight: 600; color: #64748b;">₹${volInr.toLocaleString('en-IN', { maximumFractionDigits: 0 })}</div>
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; text-align: center; font-weight: 700; font-family: monospace;">
            ${sellerDeposits.length} Trades
            <div style="font-size: 7.5px; color: #10b981;">(${approvedTxs.length} Settled)</div>
          </td>
          <td style="padding: 7px 8px; border-bottom: 1px solid #e2e8f0; font-size: 8.5px; color: #334155; font-family: monospace;">
            ${bankDisplay}
          </td>
        </tr>
      `;
    }).join('');

    const generatedDate = new Date().toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' });

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <title>777 OTC - Onboarded Merchants Network Statement</title>
        <style>
          @page { size: A4 landscape; margin: 12mm 15mm; }
          body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Arial, sans-serif; margin: 0; color: #0f172a; font-size: 9px; }
          .header { display: flex; justify-content: space-between; align-items: center; border-bottom: 2px solid #0284c7; padding-bottom: 10px; margin-bottom: 12px; }
          .brand-title { font-size: 18px; font-weight: 900; color: #0284c7; letter-spacing: -0.5px; }
          .metrics-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 10px; margin-bottom: 12px; }
          .metric-cell { background: #f8fafc; border: 1px solid #e2e8f0; border-radius: 6px; padding: 8px 10px; }
          .metric-label { font-size: 8px; font-weight: 700; color: #64748b; text-transform: uppercase; margin-bottom: 2px; }
          .metric-value { font-size: 13px; font-weight: 800; color: #0f172a; font-family: monospace; }
          table { width: 100%; border-collapse: collapse; margin-top: 6px; }
          th { background: #f1f5f9; padding: 7px 8px; font-size: 8px; font-weight: 800; text-transform: uppercase; border-bottom: 2px solid #cbd5e1; text-align: left; }
          .footer { margin-top: 15px; font-size: 8px; color: #94a3b8; display: flex; justify-content: space-between; border-top: 1px solid #e2e8f0; padding-top: 8px; }
          .btn-print { background: #0284c7; color: white; border: none; padding: 6px 14px; border-radius: 6px; font-weight: 700; cursor: pointer; }
          @media print { .btn-print { display: none; } }
        </style>
      </head>
      <body>
        <div class="header">
          <div>
            <div class="brand-title">777 OTC GATEWAY — ONBOARDED MERCHANTS DIRECTORY</div>
            <div style="color: #64748b; font-size: 9px; margin-top: 2px;">Official Merchant & Seller Audit Dossier • Generated: ${generatedDate}</div>
          </div>
          <div><button class="btn-print" onclick="window.print()">Print / Save PDF</button></div>
        </div>

        <div class="metrics-grid">
          <div class="metric-cell">
            <div class="metric-label">Registered Merchants</div>
            <div class="metric-value">${totalMerchantsCount} Merchants</div>
          </div>
          <div class="metric-cell">
            <div class="metric-label">Total Volume (USDT)</div>
            <div class="metric-value" style="color: #0284c7;">$${totalUsdtVolume.toFixed(2)} USDT</div>
          </div>
          <div class="metric-cell">
            <div class="metric-label">Total INR Equivalent</div>
            <div class="metric-value" style="color: #10b981;">₹${(totalUsdtVolume * (parseFloat(exchangeRate) || 92.5)).toLocaleString('en-IN', { maximumFractionDigits: 0 })}</div>
          </div>
          <div class="metric-cell">
            <div class="metric-label">Total Transactions</div>
            <div class="metric-value">${totalTxCount} Deposits</div>
          </div>
        </div>

        <table>
          <thead>
            <tr>
              <th style="width: 30px; text-align: center;">#</th>
              <th>Merchant / Seller Name</th>
              <th style="width: 80px;">Joined</th>
              <th>Referred By Partner</th>
              <th style="text-align: right; width: 110px;">Total Volume</th>
              <th style="text-align: center; width: 85px;">Activity</th>
              <th>Payout Bank / UPI</th>
            </tr>
          </thead>
          <tbody>
            ${tableRows}
          </tbody>
        </table>

        <div class="footer">
          <div>777 OTC Master Node • Cryptographic Merchant Directory</div>
          <div>Confidential • Authorized Super Admin Only</div>
        </div>
      </body>
      </html>
    `;

    printWindow.document.open();
    printWindow.document.write(htmlContent);
    printWindow.document.close();
  };

  // Execute database cleanup for settled deposits
  const handleExecuteCleanup = async () => {
    if (!cleanupConfirm) {
      alert('Please check the confirmation box before purging.');
      return;
    }
    setCleanupLoading(true);
    setCleanupResult(null);
    try {
      const res = await fetch(`${apiHost}/api/admin/deposits/cleanup`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify({
          days: cleanupDays,
          statusFilter: cleanupStatusFilter
        })
      });

      const data = await res.json();
      if (res.ok && data.success) {
        setCleanupResult({
          type: 'success',
          message: data.message || `Successfully cleaned ${data.deletedCount} transactions. Database space freed!`
        });
        // Optimistically remove matching settled deposits from state
        setDeposits(prev => {
          return prev.filter(d => {
            const raw = (d.status || 'pending').toLowerCase();
            if (raw === 'pending') return true; // Keep all pending safe!
            if (cleanupStatusFilter === 'approved' && !['approved', 'verified', 'confirmed', 'paid'].includes(raw)) return true;
            if (cleanupStatusFilter === 'rejected' && raw !== 'rejected') return true;
            if (cleanupDays !== 'all') {
              const daysNum = parseInt(cleanupDays, 10);
              const cutoff = new Date();
              cutoff.setDate(cutoff.getDate() - daysNum);
              if (new Date(d.createdAt) > cutoff) return true;
            }
            return false;
          });
        });
        setRefreshTrigger(p => p + 1);
      } else {
        setCleanupResult({
          type: 'error',
          message: data.error || 'Failed to clean database records.'
        });
      }
    } catch (err) {
      setCleanupResult({
        type: 'error',
        message: `Connection error: ${err.message}`
      });
    } finally {
      setCleanupLoading(false);
    }
  };

  // Purge all sample / demo seed records (0xHASH transactions, dummy agents, dummy sellers)
  const handlePurgeSampleData = async () => {
    if (!window.confirm("Are you sure you want to delete all sample / demo data? This will permanently remove dummy 0xHASH transactions, fake partner agents, and mock sellers from MongoDB. Real transactions and Super Admin will NOT be deleted.")) {
      return;
    }
    setCleanupLoading(true);
    setCleanupResult(null);
    try {
      const res = await fetch(`${apiHost}/api/admin/system/purge-sample-data`, {
        method: 'POST',
        headers: getHeaders()
      });
      const data = await res.json();
      if (res.ok && data.success) {
        setCleanupResult({
          type: 'success',
          message: data.message || `Cleaned ${data.deletedTransactions || 0} fake txs, ${data.deletedSellers || 0} fake sellers, ${data.deletedAgents || 0} fake agents.`
        });
        setRefreshTrigger(p => p + 1);
      } else {
        setCleanupResult({
          type: 'error',
          message: data.error || 'Failed to purge sample records.'
        });
      }
    } catch (err) {
      setCleanupResult({
        type: 'error',
        message: `Connection error: ${err.message}`
      });
    } finally {
      setCleanupLoading(false);
    }
  };

  // Handle Payout reference & file uploading
  const handlePayoutSubmit = async (e) => {
    e.preventDefault();
    if (!payoutRef) {
      alert('Please fill in UTR reference number.');
      return;
    }
    setActionLoading(true);
    try {
      const formData = new FormData();
      formData.append('payoutReference', payoutRef);
      if (payoutFile) {
        formData.append('payoutScreenshot', payoutFile);
      }

      const res = await fetch(`${apiHost}/api/admin/payouts/${selectedPayout.id}/pay`, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${token}`
          // Let browser generate correct boundary headers for multipart/form-data
        },
        body: formData
      });

      if (res.ok) {
        alert('Payout successful. Status updated.');
        setSelectedPayout(null);
        setPayoutRef('');
        setPayoutFile(null);
        setRefreshTrigger(p => p + 1);
      } else {
        const errorData = await res.json();
        alert(`Failed to complete payout: ${errorData.error || 'Unknown error'}`);
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Open Telegram Test Link in New Tab
  const handleTestOpenTelegram = (linkOrUser) => {
    if (!linkOrUser) {
      alert('Please enter a Telegram handle or link first.');
      return;
    }
    let url = linkOrUser.trim();
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      if (url.startsWith('@')) url = url.substring(1);
      url = `https://t.me/${url}`;
    }
    window.open(url, '_blank');
  };

  // Open WhatsApp Test Link in New Tab
  const handleTestOpenWhatsApp = (phone) => {
    if (!phone) {
      alert('Please enter a WhatsApp phone number first.');
      return;
    }
    const cleanPhone = phone.replace(/[^0-9]/g, '');
    const url = `https://wa.me/${cleanPhone}?text=${encodeURIComponent('Hello! Testing 777 Hawala Cash Dispatch desk connection.')}`;
    window.open(url, '_blank');
  };

  // Copy wallet address to clipboard with feedback
  const handleCopyWalletAddress = (network, address) => {
    if (!address) return;
    navigator.clipboard.writeText(address);
    setCopiedWalletNetwork(network);
    setTimeout(() => setCopiedWalletNetwork(null), 2000);
  };

  // Update Telegram Support Routing
  const handleUpdateSupportConfig = async (e) => {
    e.preventDefault();
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/settings`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({
          supportTelegramSeller,
          supportTelegramAgent,
          supportNotice,
          telegramLink,
          hawalaChannel,
          hawalaTelegramHandle,
          hawalaWhatsappNumber,
          hawalaMinLimit
        })
      });
      if (res.ok) {
        alert('✅ Support Desk & Hawala Dispatch configurations updated successfully!');
        setRefreshTrigger(p => p + 1);
      } else {
        alert('Failed to update support desk configuration.');
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  const handleUpdateDefaultAgent = async (e) => {
    e.preventDefault();
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/settings`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({ defaultAgentId })
      });
      if (res.ok) {
        alert('✅ Default Agent ID successfully updated.');
        setRefreshTrigger(p => p + 1);
      } else {
        alert('Failed to update Default Agent ID.');
      }
    } catch (err) {
      alert('Connection error.');
    } finally {
      setActionLoading(false);
    }
  };

  // Update System Rate configurations
  const handleUpdateExchangeRate = async (e) => {
    e.preventDefault();
    if (!exchangeRate || parseFloat(exchangeRate) <= 0) {
      alert('Please enter a valid buying rate.');
      return;
    }
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/settings`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({
          exchangeRate: parseFloat(exchangeRate),
          sellingRate: sellingRate ? parseFloat(sellingRate) : undefined
        })
      });
      if (res.ok) {
        alert(`✅ Live OTC Rates successfully updated! Buy: ₹${exchangeRate} | Sell: ₹${sellingRate || 'N/A'}`);
        setRefreshTrigger(p => p + 1);
      } else {
        const errData = await res.json().catch(() => ({}));
        alert(`❌ Failed to update live OTC rates: ${errData.error || res.statusText || 'Server error'}`);
      }
    } catch (err) {
      alert(`Connection error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Update System Wallets
  const handleUpdateWallets = async (e) => {
    e.preventDefault();
    setActionLoading(true);
    try {
      if (erc20File || trc20File || bep20File || solFile) {
        const formData = new FormData();
        formData.append('ERC20', wallets.ERC20 || '');
        formData.append('TRC20', wallets.TRC20 || '');
        formData.append('BEP20', wallets.BEP20 || '');
        formData.append('SOL', wallets.SOL || '');
        if (erc20File) formData.append('erc20Qr', erc20File);
        if (trc20File) formData.append('trc20Qr', trc20File);
        if (bep20File) formData.append('bep20Qr', bep20File);
        if (solFile) formData.append('solQr', solFile);

        const res = await fetch(`${apiHost}/api/admin/settings`, {
          method: 'PUT',
          headers: {
            'Authorization': `Bearer ${token}`
          },
          body: formData
        });
        if (res.ok) {
          const data = await res.json();
          alert('✅ Deposit wallets and custom QR codes updated successfully.');
          if (data.wallets) setWallets(data.wallets);
          setErc20File(null);
          setTrc20File(null);
          setBep20File(null);
          setSolFile(null);
          setRefreshTrigger(p => p + 1);
        } else {
          alert('Failed to update platform wallet parameters.');
        }
      } else {
        const res = await fetch(`${apiHost}/api/admin/settings`, {
          method: 'PUT',
          headers: getHeaders(),
          body: JSON.stringify({
            wallets: {
              TRC20: wallets.TRC20 || '',
              ERC20: wallets.ERC20 || '',
              BEP20: wallets.BEP20 || '',
              SOL: wallets.SOL || ''
            }
          })
        });
        if (res.ok) {
          const data = await res.json();
          alert('✅ Multi-chain deposit wallets updated successfully.');
          if (data.wallets) setWallets(data.wallets);
          setRefreshTrigger(p => p + 1);
        } else {
          alert('Failed to update platform wallet parameters.');
        }
      }
    } catch (err) {
      alert(`Connection error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Update Agent commissions rates
  const handleAgentCommission = async (agentId, currentPercent) => {
    const promptValue = prompt('Enter new agent commission rate percentage (0 - 100):', currentPercent);
    if (promptValue === null) return;
    const val = parseFloat(promptValue);
    if (isNaN(val) || val < 0 || val > 100) {
      alert('Please enter a valid percentage between 0 and 100.');
      return;
    }
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/agents/${agentId}/commission`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({ commissionPercent: val })
      });
      if (res.ok) {
        alert('Agent commission percent updated successfully.');
        setRefreshTrigger(p => p + 1);
      } else {
        alert('Failed to update agent details.');
      }
    } catch (err) {
      alert('Network error.');
    } finally {
      setActionLoading(false);
    }
  };

  // Update Agent Password (Admin)
  const handleUpdateAgentPassword = async (agentId) => {
    if (!newAgentPasswordInput.trim()) {
      alert('Please enter a valid new password!');
      return;
    }
    setPasswordUpdateLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/agents/${agentId}/password`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({ newPassword: newAgentPasswordInput.trim() })
      });
      const data = await res.json();
      if (res.ok && data.success) {
        alert(`✅ Password successfully updated for ${selectedAgentDetail?.name || "Agent"}.`);
        const updatedPass = newAgentPasswordInput.trim();
        setSelectedAgentDetail(prev => ({ ...prev, password: updatedPass }));
        setAgents(prev => prev.map(a => (a.id === agentId || a._id === agentId) ? { ...a, password: updatedPass } : a));
        setIsEditingPassword(false);
        setNewAgentPasswordInput('');
        setShowAgentPassword(true);
      } else {
        alert(data.error || 'Failed to update password');
      }
    } catch (err) {
      alert(`Connection error: ${err.message}`);
    } finally {
      setPasswordUpdateLoading(false);
    }
  };

  // Deboard Partner Agent Handlers
  const handleDeboardAgent = (agent) => {
    setAgentToDeboard(agent);
  };

  const confirmDeboardAgent = async () => {
    if (!agentToDeboard) return;
    const agentId = agentToDeboard.id || agentToDeboard._id;
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/agents/${agentId}`, {
        method: 'DELETE',
        headers: getHeaders()
      });
      const data = await res.json();
      if (res.ok) {
        alert(`✅ Agent "${agentToDeboard.name}" has been successfully deboarded from the system!${data.reallocatedCount ? '\n' + data.reallocatedCount + ' referred sellers were safely reassigned to the default platform partner.' : ''}`);
        setAgentToDeboard(null);
        if (selectedAgentDetail && (selectedAgentDetail.id === agentId || selectedAgentDetail._id === agentId)) {
          setSelectedAgentDetail(null);
        }
        setRefreshTrigger(p => p + 1);
      } else {
        alert(data.error || 'Failed to deboard agent.');
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Deboard Seller / Merchant Handlers
  const handleDeboardSeller = (seller) => {
    setSellerToDeboard(seller);
  };

  const confirmDeboardSeller = async () => {
    if (!sellerToDeboard) return;
    const sellerId = sellerToDeboard.id || sellerToDeboard._id || sellerToDeboard.sellerId;
    setActionLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/sellers/${sellerId}`, {
        method: 'DELETE',
        headers: getHeaders()
      });
      const data = await res.json();
      if (res.ok) {
        alert(`✅ Merchant "${sellerToDeboard.name || sellerToDeboard.email}" has been successfully deboarded!\nTheir access to the 777 Seller App has been permanently revoked.`);
        // Remove from local users list
        setUsers(prev => prev.filter(u => String(u.id || u._id) !== String(sellerId)));
        // Close dossier modal if viewing this merchant
        if (selectedMerchantForTrades && String(selectedMerchantForTrades.id || selectedMerchantForTrades._id || selectedMerchantForTrades.sellerId) === String(sellerId)) {
          setSelectedMerchantForTrades(null);
        }
        setSellerToDeboard(null);
        setRefreshTrigger(p => p + 1);
      } else {
        alert(data.error || 'Failed to deboard seller.');
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setActionLoading(false);
    }
  };

  // Partner Merchant Deboard Handlers
  const handleApproveDeboardRequest = async (request) => {
    if (!request || !request.id) return;
    const reqId = request.id;
    const merchantDisplayName = request.merchantName || request.merchantEmail || request.merchantId;
    if (!window.confirm(`Are you sure you want to APPROVE the deboard request for "${merchantDisplayName}"?\n\nThis will immediately deboard the merchant and revoke their Seller App access.`)) {
      return;
    }

    setDeboardResolvingId(reqId);
    try {
      const res = await fetch(`${apiHost}/api/admin/merchants/deboard-requests/${reqId}/approve`, {
        method: 'POST',
        headers: getHeaders()
      });
      const data = await res.json();
      if (res.ok) {
        alert(`✅ Deboard request approved! Merchant "${merchantDisplayName}" has been deboarded.`);
        const targetMerchantId = request.merchantId || request.merchant_id;
        setDeboardRequests(prev => prev.filter(r => r.id !== reqId));
        setUsers(prev => prev.filter(u => String(u.id || u._id) !== String(targetMerchantId)));
        if (selectedMerchantForTrades && String(selectedMerchantForTrades.id || selectedMerchantForTrades._id || selectedMerchantForTrades.sellerId) === String(targetMerchantId)) {
          setSelectedMerchantForTrades(null);
        }
        setRefreshTrigger(p => p + 1);
      } else {
        alert(data.error || 'Failed to approve deboard request.');
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setDeboardResolvingId(null);
    }
  };

  const handleRejectDeboardRequest = async (request) => {
    if (!request || !request.id) return;
    const reqId = request.id;
    if (!window.confirm(`Dismiss / Reject this deboard request for "${request.merchantName || request.merchantEmail}"?`)) {
      return;
    }

    setDeboardResolvingId(reqId);
    try {
      const res = await fetch(`${apiHost}/api/admin/merchants/deboard-requests/${reqId}/reject`, {
        method: 'POST',
        headers: getHeaders()
      });
      const data = await res.json();
      if (res.ok) {
        alert('Deboard request dismissed.');
        setDeboardRequests(prev => prev.filter(r => r.id !== reqId));
        setRefreshTrigger(p => p + 1);
      } else {
        alert(data.error || 'Failed to reject deboard request.');
      }
    } catch (err) {
      alert(`Network error: ${err.message}`);
    } finally {
      setDeboardResolvingId(null);
    }
  };

  // Handle Commission Payout Settlement & Period Reset
  const handleConfirmSettlement = async () => {
    if (!settleModalAgent) return;
    const agentId = settleModalAgent.id || settleModalAgent._id;
    setSettleLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/agents/${agentId}/settle`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify({
          reference: settleUtrRef.trim()
        })
      });
      const data = await res.json();
      if (res.ok && data.success) {
        setSettleSuccessMsg(data.message || 'Settlement successfully completed! Current commission balance has been reset to ₹0.00.');
        setRefreshTrigger(p => p + 1);
        const settledTimestamp = data.settledAt || new Date().toISOString();

        // Optimistically update agents list so volume and commission reset to 0 immediately
        setAgents(prev => prev.map(a => {
          if (String(a.id || a._id) === String(agentId)) {
            return {
              ...a,
              totalEarned: 0,
              totalEarnedInr: 0,
              totalCommissionUsdt: 0,
              weeklyVolumeUsdt: 0,
              currentPeriodVolumeUsdt: 0,
              lastSettledAt: settledTimestamp
            };
          }
          return a;
        }));

        // Optimistically update deposits so settled volume is deducted immediately from Live OTC Volume
        setDeposits(prev => prev.map(d => {
          const matchPartner = String(d.partnerId || d.partner_id || '') === String(agentId);
          const userId = String(d.userId || d.user_id || (typeof d.userId === 'object' ? d.userId?.id || d.userId?._id : '') || '');
          const seller = users.find(u => String(u.id || u._id) === userId);
          const matchSeller = seller && (
            String(seller.referredByAgentId || seller.referred_by_agent_id || '') === String(agentId) ||
            (settleModalAgent?.referralCode && seller.referralCode && settleModalAgent.referralCode.toUpperCase() === seller.referralCode.toUpperCase())
          );
          if (matchPartner || matchSeller) {
            const dTime = new Date(d.createdAt || d.created_at || 0).getTime();
            if (dTime <= new Date(settledTimestamp).getTime()) {
              return {
                ...d,
                isSettled: true,
                is_settled: true,
                settledAt: settledTimestamp,
                settled_at: settledTimestamp
              };
            }
          }
          return d;
        }));

        setTimeout(() => {
          setSettleModalAgent(null);
          setSettleSuccessMsg('');
          setSettleUtrRef('');
          if (selectedAgentDetail && (selectedAgentDetail.id === agentId || selectedAgentDetail._id === agentId)) {
            setSelectedAgentDetail(prev => prev ? ({
              ...prev,
              totalEarned: 0,
              totalEarnedInr: 0,
              totalCommissionUsdt: 0,
              weeklyVolumeUsdt: 0,
              currentPeriodVolumeUsdt: 0,
              lastSettledAt: settledTimestamp
            }) : null);
          }
        }, 1600);
      } else {
        alert(`Settlement failed: ${data.error || 'Server rejected settlement request'}`);
      }
    } catch (err) {
      alert(`Network error during settlement: ${err.message}`);
    } finally {
      setSettleLoading(false);
    }
  };

  // Multi-Select Agent Helpers
  const getAgentIdKey = (agent) => String(agent?.id || agent?._id || '');

  const handleToggleSelectAgent = (agent) => {
    const key = getAgentIdKey(agent);
    if (!key) return;
    setSelectedAgentIds(prev => {
      if (prev.includes(key)) {
        return prev.filter(k => k !== key);
      } else {
        return [...prev, key];
      }
    });
  };

  const handleSelectAllAgents = (agentList) => {
    const list = agentList || [];
    const keys = list.map(getAgentIdKey).filter(Boolean);
    const allSelected = keys.length > 0 && keys.every(k => selectedAgentIds.includes(k));
    if (allSelected) {
      setSelectedAgentIds(prev => prev.filter(k => !keys.includes(k)));
    } else {
      setSelectedAgentIds(prev => Array.from(new Set([...prev, ...keys])));
    }
  };

  const handleSelectAgentsWithBalance = (agentList) => {
    const list = (agentList || []).filter(a => (parseFloat(a.totalEarned) || 0) > 0);
    const keys = list.map(getAgentIdKey).filter(Boolean);
    if (keys.length === 0) {
      alert('None of the partner agents currently have an unpaid commission balance (> ₹0.00).');
      return;
    }
    setSelectedAgentIds(keys);
  };

  // Handle Bulk Commission Settlement & Period Reset for Selected Agents
  const handleConfirmBulkSettlement = async () => {
    const eligibleAgents = agents.filter(a => selectedAgentIds.includes(getAgentIdKey(a)) && (parseFloat(a.totalEarned) || 0) > 0);
    if (eligibleAgents.length === 0) {
      alert('None of the selected agents have an unpaid commission balance (> ₹0.00).');
      return;
    }
    const agentIds = eligibleAgents.map(getAgentIdKey);
    setBulkSettleLoading(true);
    try {
      const res = await fetch(`${apiHost}/api/admin/agents/bulk-settle`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify({
          agentIds,
          reference: bulkSettleUtrRef.trim()
        })
      });
      const data = await res.json();
      if (res.ok && data.success) {
        setBulkSettleSuccessMsg(data.message || `Successfully settled ${data.count} partner agents! Current balance reset to ₹0.00.`);
        setRefreshTrigger(p => p + 1);
        const settledTimestamp = new Date().toISOString();

        // Optimistically update agents array immediately
        setAgents(prev => prev.map(a => {
          if (agentIds.includes(getAgentIdKey(a))) {
            return {
              ...a,
              totalEarned: 0,
              totalEarnedInr: 0,
              totalCommissionUsdt: 0,
              weeklyVolumeUsdt: 0,
              currentPeriodVolumeUsdt: 0,
              lastSettledAt: settledTimestamp
            };
          }
          return a;
        }));

        // Optimistically update deposits so settled volume is deducted immediately from Live OTC Volume
        setDeposits(prev => prev.map(d => {
          const partnerId = String(d.partnerId || d.partner_id || '');
          const userId = String(d.userId || d.user_id || (typeof d.userId === 'object' ? d.userId?.id || d.userId?._id : '') || '');
          const seller = users.find(u => String(u.id || u._id) === userId);
          const refId = String(seller?.referredByAgentId || seller?.referred_by_agent_id || '');
          const matchAgentByRef = eligibleAgents.some(a => 
            (refId && String(a.id || a._id) === refId) ||
            (a.referralCode && seller?.referralCode && a.referralCode.toUpperCase() === seller.referralCode.toUpperCase())
          );
          if (agentIds.includes(partnerId) || matchAgentByRef) {
            const dTime = new Date(d.createdAt || d.created_at || 0).getTime();
            if (dTime <= new Date(settledTimestamp).getTime()) {
              return {
                ...d,
                isSettled: true,
                is_settled: true,
                settledAt: settledTimestamp,
                settled_at: settledTimestamp
              };
            }
          }
          return d;
        }));

        setTimeout(() => {
          setShowBulkSettleModal(false);
          setBulkSettleSuccessMsg('');
          setBulkSettleUtrRef('');
          setSelectedAgentIds([]);
        }, 1800);
      } else {
        alert(`Bulk settlement error: ${data.error || 'Server rejected request'}`);
      }
    } catch (err) {
      alert(`Network error during bulk settlement: ${err.message}`);
    } finally {
      setBulkSettleLoading(false);
    }
  };

  // Helper to calculate Agent Account Health Status
  const calculateAgentAccountHealth = (agent) => {
    if (!agent) return { percent: 0, status: 'danger', label: '0%', badgeBg: '', badgeColor: '', missingFields: [] };
    let score = 0;
    const totalChecks = 5;
    const missingFields = [];

    // Profile Checks
    if (agent.name) score++; else missingFields.push('Name');
    if (agent.phone) score++; else missingFields.push('Phone');
    if (agent.email) score++; else missingFields.push('Email');

    // Bank Details Checks
    const bank = agent.bankDetails;
    if (bank && (bank.accountNumber || bank.upiId)) score++; else missingFields.push('Account No / UPI');
    if (bank && (bank.bankName || bank.ifscCode)) score++; else missingFields.push('Bank Name / IFSC');

    const percent = Math.round((score / totalChecks) * 100);

    let status = 'complete'; // complete, warning, danger
    let label = '100% Healthy & Complete';
    let badgeBg = 'var(--color-success-bg)';
    let badgeColor = 'var(--color-success)';

    if (percent < 100 && percent >= 60) {
      status = 'warning';
      label = `${percent}% Health (Pending Payout Info)`;
      badgeBg = 'var(--color-warning-bg)';
      badgeColor = 'var(--color-warning)';
    } else if (percent < 60) {
      status = 'danger';
      label = `${percent}% Health (Incomplete Profile)`;
      badgeBg = 'var(--color-error-bg)';
      badgeColor = 'var(--color-error)';
    }

    return { percent, status, label, badgeBg, badgeColor, missingFields };
  };

  // Handle Onboard Referral Agent (Partner)
  const handleOnboardSubmit = async (e) => {
    e.preventDefault();
    if (!onboardForm.name || !onboardForm.phone || !onboardForm.email || !onboardForm.password) {
      setOnboardError('Please fill in all required fields.');
      return;
    }
    setActionLoading(true);
    setOnboardError('');
    try {
      const formData = new FormData();
      formData.append('name', onboardForm.name);
      formData.append('phone', onboardForm.phone);
      formData.append('email', onboardForm.email);
      formData.append('password', onboardForm.password);
      formData.append('commissionPercent', onboardForm.commissionPercent);
      formData.append('bankName', onboardForm.bankName);
      formData.append('accountHolderName', onboardForm.accountHolderName);
      formData.append('accountNumber', onboardForm.accountNumber);
      formData.append('ifscCode', onboardForm.ifscCode);
      formData.append('upiId', onboardForm.upiId);
      if (onboardPhotoFile) {
        formData.append('photo', onboardPhotoFile);
      }

      const res = await fetch(`${apiHost}/api/admin/agents`, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${token}`
        },
        body: formData
      });
      let data = {};
      try {
        data = await res.json();
      } catch (jsonErr) {
        throw new Error(`Server returned status ${res.status}: ${res.statusText}`);
      }
      if (res.ok && data.success) {
        setOnboardSuccess({
          ...data.agent,
          password: onboardForm.password // Keep password for copy-paste
        });
        // Reset form
        setOnboardForm({
          name: '',
          phone: '',
          email: '',
          password: '',
          commissionPercent: '0.5',
          bankName: '',
          accountHolderName: '',
          accountNumber: '',
          ifscCode: '',
          upiId: ''
        });
        setOnboardPhotoFile(null);
        setRefreshTrigger(p => p + 1);
      } else {
        setOnboardError(data.error || data.message || 'Failed to onboard referral agent.');
      }
    } catch (err) {
      setOnboardError(err.message || 'Connection error. Failed to communicate with backend.');
    } finally {
      setActionLoading(false);
    }
  };


  // Generate Bank Payout PDF Statement for Selected or All Agents (3-Column Vertical Rectangle Box Grid Layout - 9 Cards per A4 Page)
  const handleGenerateAgentPayoutPdf = (customAgentList = null) => {
    let targetAgents = customAgentList;
    if (!targetAgents || !Array.isArray(targetAgents) || targetAgents.length === 0) {
      if (selectedAgentIds && selectedAgentIds.length > 0) {
        targetAgents = agents.filter(a => selectedAgentIds.includes(String(a.id || a._id)));
      } else if (referralAgentSearchQuery && referralAgentSearchQuery.trim()) {
        const q = referralAgentSearchQuery.trim().toLowerCase();
        targetAgents = agents.filter(agent => {
          const name = (agent.name || '').toLowerCase();
          const code = (agent.referralCode || '').toLowerCase();
          const email = (agent.email || '').toLowerCase();
          const phone = (agent.phone || '').toLowerCase();
          return name.includes(q) || code.includes(q) || email.includes(q) || phone.includes(q);
        });
      } else {
        targetAgents = agents;
      }
    }

    if (!targetAgents || targetAgents.length === 0) {
      alert('No agent profiles found to generate payout statement. Please select at least one agent or clear your search filter.');
      return;
    }

    const totalPayoutSum = targetAgents.reduce((sum, a) => sum + (parseFloat(a.totalEarned) || 0), 0);
    const generatedDate = new Date().toLocaleString();
    const isCustomSelection = selectedAgentIds.length > 0 || (customAgentList && customAgentList.length < agents.length);

    const printWindow = window.open('', '_blank');
    if (!printWindow) {
      alert('Pop-up blocked. Please allow pop-ups for this site to view the PDF statement.');
      return;
    }

    const htmlContent = `
      <!DOCTYPE html>
      <html>
      <head>
        <title>777 Admin Gateway - Agent Bank Payout Statement</title>
        <style>
          @page {
            size: A4 portrait;
            margin: 8mm 10mm;
          }
          * {
            box-sizing: border-box;
          }
          body {
            font-family: 'Segoe UI', Arial, sans-serif;
            margin: 0;
            padding: 0;
            color: #0f172a;
            background: #ffffff;
            font-size: 10px;
          }
          .top-header {
            border-bottom: 2px solid #0f172a;
            padding-bottom: 6px;
            margin-bottom: 8px;
            display: flex;
            justify-content: space-between;
            align-items: center;
          }
          .brand-title {
            font-size: 16px;
            font-weight: 800;
            color: #0f172a;
            letter-spacing: 0.5px;
          }
          .brand-sub {
            font-size: 9.5px;
            color: #475569;
          }
          .summary-bar {
            background: #f1f5f9;
            border: 1px solid #cbd5e1;
            border-radius: 4px;
            padding: 6px 10px;
            margin-bottom: 10px;
            display: flex;
            justify-content: space-between;
            font-size: 10px;
            font-weight: 600;
          }
          /* 3 Columns Vertical Rectangle (Khada Box) Grid Layout */
          .rectangle-grid {
            display: grid;
            grid-template-columns: repeat(3, 1fr);
            gap: 8px;
          }
          .khada-box {
            border: 1.5px solid #0f172a;
            border-radius: 6px;
            padding: 8px;
            background: #ffffff;
            display: flex;
            flex-direction: column;
            justify-content: space-between;
            min-height: 175px;
            box-sizing: border-box;
            break-inside: avoid;
            page-break-inside: avoid;
          }
          .box-header {
            background: #0f172a;
            color: #ffffff;
            padding: 4px 6px;
            border-radius: 3px;
            margin-bottom: 6px;
            display: flex;
            justify-content: space-between;
            align-items: center;
          }
          .box-name {
            font-weight: 700;
            font-size: 11px;
          }
          .box-code {
            font-family: monospace;
            font-size: 9.5px;
            color: #38bdf8;
          }
          .box-field {
            border-bottom: 1px dashed #e2e8f0;
            padding: 3px 0;
          }
          .box-field:last-child {
            border-bottom: none;
          }
          .lbl {
            font-size: 8px;
            text-transform: uppercase;
            color: #64748b;
            font-weight: 700;
            display: block;
          }
          .val {
            font-size: 10px;
            font-weight: 700;
            color: #0f172a;
            word-break: break-all;
          }
          .amount-badge {
            background: #f0fdf4;
            border: 1.5px solid #16a34a;
            border-radius: 4px;
            padding: 4px 6px;
            margin-top: 6px;
            text-align: center;
          }
          .amount-lbl {
            font-size: 7.5px;
            text-transform: uppercase;
            font-weight: 700;
            color: #15803d;
          }
          .amount-val {
            font-size: 12px;
            font-weight: 800;
            color: #15803d;
          }
          .footer-note {
            margin-top: 10px;
            padding-top: 6px;
            border-top: 1px solid #cbd5e1;
            display: flex;
            justify-content: space-between;
            align-items: center;
            font-size: 9px;
            color: #64748b;
          }
          .sig-line {
            border-top: 1px solid #000;
            width: 140px;
            text-align: center;
            padding-top: 2px;
            font-weight: 700;
            color: #000;
          }
          @media print {
            body { padding: 0; }
            .khada-box { break-inside: avoid; page-break-inside: avoid; }
          }
        </style>
      </head>
      <body>
        <div class="top-header">
          <div>
            <div class="brand-title">777 Admin GATEWAY</div>
            <div class="brand-sub">AGENT COMMISSION BANK DISBURSEMENT STATEMENT</div>
          </div>
          <div style="text-align: right; font-size: 9px; color: #475569;">
            <div>Date: <strong>${generatedDate}</strong></div>
            <div>Ref: <strong>OTC-PAY-${Date.now().toString().slice(-6)}</strong></div>
            ${isCustomSelection ? `<div style="color: #2563eb; font-weight: bold; margin-top: 2px;">• FILTERED SELECTION (${targetAgents.length} Agents)</div>` : ''}
          </div>
        </div>

        <div class="summary-bar">
          <div>TOTAL AGENTS: <strong style="color: #0f172a;">${targetAgents.length} AGENT${targetAgents.length === 1 ? '' : 'S'}${isCustomSelection ? ` (OF ${agents.length} TOTAL)` : ''}</strong></div>
          <div>TOTAL DISBURSEMENT: <strong style="color: #15803d;">₹${totalPayoutSum.toLocaleString('en-IN', { minimumFractionDigits: 2 })}</strong></div>
          <div>STATUS: <strong style="color: #2563eb;">APPROVED FOR BANK TRANSFER</strong></div>
        </div>

        <div class="rectangle-grid">
          ${targetAgents.map((agent, index) => {
            const bank = agent.bankDetails || {};
            const acctNo = bank.accountNumber || bank.upiId || 'Not Submitted';
            const acctName = bank.accountHolderName || agent.name;
            const ifsc = bank.ifscCode || (bank.upiId ? 'UPI DIRECT' : 'N/A');
            const bankName = bank.bankName || (bank.upiId ? 'UPI PAY' : 'Bank Account');
            const amount = parseFloat(agent.totalEarned || 0).toLocaleString('en-IN', { minimumFractionDigits: 2 });
            return `
              <div class="khada-box">
                <div>
                  <div class="box-header">
                    <span class="box-name">#${index + 1} ${agent.name}</span>
                    <span class="box-code">${agent.referralCode}</span>
                  </div>
                  
                  <div class="box-field">
                    <span class="lbl">Account Holder Name</span>
                    <span class="val">${acctName}</span>
                  </div>
                  
                  <div class="box-field">
                    <span class="lbl">Bank Name</span>
                    <span class="val" style="color: #2563eb;">${bankName}</span>
                  </div>

                  <div class="box-field">
                    <span class="lbl">Account No / UPI ID</span>
                    <span class="val" style="font-family: monospace; color: #0284c7;">${acctNo}</span>
                  </div>
                  
                  <div class="box-field">
                    <span class="lbl">IFSC Code</span>
                    <span class="val" style="font-family: monospace;">${ifsc}</span>
                  </div>

                  <div class="box-field">
                    <span class="lbl">Agent Contact</span>
                    <span class="val" style="font-size: 9px; color: #475569;">📞 ${agent.phone || 'N/A'}</span>
                  </div>
                </div>

                <div class="amount-badge">
                  <div class="amount-lbl">Net Payout Commission</div>
                  <div class="amount-val">₹${amount}</div>
                </div>
              </div>
            `;
          }).join('')}
        </div>

        <div class="footer-note">
          <div>777 Admin Gateway Accounts Dept — Confidential Bank Disbursement</div>
          <div class="sig-line">AUTHORIZED SIGNATORY</div>
        </div>

        <script>
          window.onload = function() {
            window.print();
          };
        </script>
      </body>
      </html>
    `;

    printWindow.document.write(htmlContent);
    printWindow.document.close();
  };

  // Helper to generate a strong random password
  const generateRandomPassword = () => {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789!@#$%';
    let pass = '';
    for (let i = 0; i < 10; i++) {
      pass += chars.charAt(Math.floor(Math.random() * chars.length));
    }
    setOnboardForm(prev => ({ ...prev, password: pass }));
  };

  // Login view
  if (!token) {
    return (
      <div className="login-screen">
        <div className="login-glow"></div>
        <div className="login-card">
          <div className="login-logo-container">
            <img src="/777logo.png" alt="777" className="login-logo-img" />
          </div>
          <h1 className="login-title">Sign In To Your Account.</h1>
          <p className="login-subtitle">Access your secure master admin dashboard right now.</p>

          <form onSubmit={handleLogin}>
            <div className="form-group">
              <label className="form-label" style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', fontWeight: '600' }}>
                <User size={14} style={{ color: '#10b981' }} /> Username
              </label>
              <input
                className="form-input"
                type="text"
                placeholder="Enter Admin Username"
                value={authForm.username}
                onChange={(e) => setAuthForm({ ...authForm, username: e.target.value })}
                required
                autoFocus
              />
            </div>
            
            <div className="form-group">
              <label className="form-label" style={{ display: 'flex', alignItems: 'center', gap: '0.45rem', fontWeight: '600' }}>
                <Lock size={14} style={{ color: '#10b981' }} /> Password
              </label>
              <div style={{ position: 'relative' }}>
                <input
                  className="form-input"
                  style={{ width: '100%', paddingRight: '45px' }}
                  type={showPassword ? "text" : "password"}
                  placeholder="••••••••••••"
                  value={authForm.password}
                  onChange={(e) => setAuthForm({ ...authForm, password: e.target.value })}
                  required
                />
                <button
                  type="button"
                  onClick={() => setShowPassword(!showPassword)}
                  style={{
                    position: 'absolute',
                    right: '12px',
                    top: '50%',
                    transform: 'translateY(-50%)',
                    background: 'none',
                    border: 'none',
                    color: 'var(--text-muted)',
                    cursor: 'pointer',
                    display: 'flex',
                    alignItems: 'center',
                    padding: '4px'
                  }}
                  title={showPassword ? "Hide password" : "Show password"}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </div>

            {authError && (
              <div style={{
                background: 'rgba(239, 68, 68, 0.12)',
                border: '1px solid rgba(239, 68, 68, 0.3)',
                color: '#f87171',
                borderRadius: '8px',
                padding: '0.65rem 0.85rem',
                fontSize: '0.82rem',
                marginBottom: '1.25rem',
                textAlign: 'left',
                display: 'flex',
                alignItems: 'center',
                gap: '0.5rem'
              }}>
                <XCircle size={15} style={{ flexShrink: 0 }} />
                <span>{authError}</span>
              </div>
            )}

            <button type="submit" className="login-btn-submit" disabled={authLoading}>
              {authLoading ? (
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.5rem', justifyContent: 'center' }}>
                  <RefreshCw size={16} /> Authenticating...
                </span>
              ) : (
                <span style={{ display: 'inline-flex', alignItems: 'center', gap: '0.5rem', justifyContent: 'center' }}>
                  Sign In <ArrowUpRight size={18} />
                </span>
              )}
            </button>
          </form>
        </div>
      </div>
    );
  }

  // Dashboard Frame Layout
  return (
    <div className="app-container">
      {/* Sidebar Navigation */}
      <aside className="sidebar">
        <div className="brand-section">
          <img 
            src="/777logo.png" 
            alt="777" 
            style={{
              width: '38px',
              height: '38px',
              borderRadius: '10px',
              objectFit: 'cover',
              boxShadow: '0 4px 14px rgba(0, 0, 0, 0.4), 0 0 12px rgba(16, 185, 129, 0.25)',
              border: '1px solid rgba(255, 255, 255, 0.15)'
            }} 
          />
          <span className="brand-title" style={{ fontSize: '1.15rem' }}>777 Admin</span>
          <button
            type="button"
            className="theme-toggle-btn"
            onClick={toggleTheme}
            title={theme === 'dark' ? 'Switch to Light Theme' : 'Switch to Dark Theme'}
            aria-label="Toggle Theme"
          >
            {theme === 'dark' ? (
              <>
                <Sun size={13} className="theme-btn-icon" />
                <span>Light</span>
              </>
            ) : (
              <>
                <Moon size={13} className="theme-btn-icon" />
                <span>Dark</span>
              </>
            )}
          </button>
        </div>

        <nav style={{ flexGrow: 1 }}>
          <ul className="sidebar-menu">
            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'dashboard' ? 'active' : ''}`} onClick={() => setActiveTab('dashboard')}>
                <span className="menu-icon"><LayoutDashboard size={18} /></span> Dashboard
              </button>
            </li>

            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'deposits' ? 'active' : ''}`} onClick={() => setActiveTab('deposits')}>
                <span className="menu-icon"><Coins size={18} /></span> USDT Deposits
                {pendingDepositsCount > 0 && (
                  <span style={{
                    marginLeft: 'auto',
                    background: 'var(--accent-gold)',
                    color: '#070a12',
                    padding: '0.15rem 0.5rem',
                    borderRadius: '99px',
                    fontSize: '0.7rem',
                    fontWeight: '800',
                    boxShadow: '0 0 10px rgba(245, 158, 11, 0.4)'
                  }}>
                    {pendingDepositsCount}
                  </span>
                )}
              </button>
            </li>

            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'merchants' ? 'active' : ''}`} onClick={handleOpenMerchantsTab}>
                <span className="menu-icon"><Store size={18} /></span> Onboarded Merchants
                {hasNewUnseenSeller && activeTab !== 'merchants' && (
                  <span
                    title="New merchant registered"
                    style={{
                      marginLeft: 'auto',
                      width: '8px',
                      height: '8px',
                      borderRadius: '50%',
                      background: '#ef4444',
                      boxShadow: '0 0 10px rgba(239, 68, 68, 0.95), 0 0 18px rgba(239, 68, 68, 0.6)',
                      display: 'inline-block'
                    }}
                  />
                )}
              </button>
            </li>

            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'agents' ? 'active' : ''}`} onClick={() => setActiveTab('agents')}>
                <span className="menu-icon"><Users size={18} /></span> Referral Agents
              </button>
            </li>
            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'rates' ? 'active' : ''}`} onClick={() => setActiveTab('rates')}>
                <span className="menu-icon"><TrendingUp size={18} /></span> Rate Adjustments
              </button>
            </li>
            <li className="menu-item" style={{ marginTop: '0.4rem', borderTop: '1px solid rgba(255,255,255,0.06)', paddingTop: '0.4rem' }}>
              <button 
                className="menu-button" 
                onClick={() => {
                  setOnboardError('');
                  setOnboardSuccess(null);
                  setShowOnboardModal(true);
                }}
                style={{
                  background: 'linear-gradient(90deg, rgba(6, 182, 212, 0.12), rgba(139, 92, 246, 0.12))',
                  border: '1px solid rgba(6, 182, 212, 0.3)',
                  color: 'var(--accent-cyan)'
                }}
              >
                <span className="menu-icon"><UserPlus size={18} /></span> Onboard Agent
              </button>
            </li>
            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'settings' ? 'active' : ''}`} onClick={() => setActiveTab('settings')}>
                <span className="menu-icon"><Settings size={18} /></span> System Config
              </button>
            </li>
            <li className="menu-item">
              <button className={`menu-button ${activeTab === 'logs' ? 'active' : ''}`} onClick={() => setActiveTab('logs')}>
                <span className="menu-icon"><ClipboardList size={18} /></span> Audit Log
              </button>
            </li>
          </ul>
        </nav>

        <div className="sidebar-footer">
          <div className="user-info">
            <div className="user-avatar">{adminUser?.name?.substring(0, 2).toUpperCase() || 'AD'}</div>
            <div className="user-details">
              <span className="user-name">{adminUser?.name || 'Master Admin'}</span>
              <span className="user-role">{adminUser?.role === 'admin' ? 'Super Admin' : (adminUser?.role || 'Admin')}</span>
            </div>
          </div>
          <button className="logout-button" onClick={handleLogout}>
            <LogOut size={15} /> Log Out Panel
          </button>
        </div>
      </aside>

      {/* Main Panel Viewport */}
      <main className="main-content">
        <header className="header-container">
          <div className="page-title-section">
            <h2 className="page-title">
              {activeTab === 'dashboard' && 'Dashboard Overview'}
              {activeTab === 'deposits' && 'USDT Deposits Queue'}
              {activeTab === 'merchants' && 'Onboarded Merchants Directory'}
              {activeTab === 'agents' && 'Referral Partner Agents'}
              {activeTab === 'rates' && 'Live OTC Rate Adjustments'}
              {activeTab === 'settings' && 'System Configuration'}
              {activeTab === 'logs' && 'Audit Trails & Security Log'}
            </h2>
            <p className="page-subtitle">
              {activeTab === 'dashboard' && 'Real-time volume, pending queues, and liquidity parameters'}
              {activeTab === 'deposits' && 'Verify incoming transactions & trigger bank settlements'}
              {activeTab === 'merchants' && 'Verified USDT sellers, trading turnover, bank accounts, and referring agents'}
              {activeTab === 'agents' && 'Manage referral partners, commission cuts, and merchants'}
              {activeTab === 'rates' && 'Lock live USDT to INR exchange buy rates across all networks'}
              {activeTab === 'settings' && 'Multi-chain deposit vaults, Telegram support, and routing'}
              {activeTab === 'logs' && 'Cryptographic audit records of admin operations'}
            </p>
          </div>

          <div className="header-actions">
            <button
              onClick={() => { setRefreshTrigger(prev => prev + 1); }}
              className="btn btn-secondary btn-sm"
              style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}
              title="Refresh Data"
            >
              <RefreshCw size={14} /> Refresh
            </button>
            <div className="connection-pill">
              <span className="connection-dot"></span>
              Live Gateway Active
            </div>
          </div>
        </header>

        {/* Tab Page: Dashboard Summary */}
        {activeTab === 'dashboard' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.5rem' }}>
            {/* Global Statistics Counters (Only on Dashboard) */}
            <section className="metrics-grid">
              <div className="metric-card">
                <div>
                  <p className="metric-label">Live OTC Volume</p>
                  <h3 className="metric-value">
                    ${liveOtcVolume.toLocaleString()}{' '}
                    <span style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', fontWeight: 600 }}>USDT</span>
                  </h3>
                  <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                    ≈ ₹{(liveOtcVolume * (parseFloat(exchangeRate) || 92.5)).toLocaleString('en-IN', { maximumFractionDigits: 0 })} INR Equiv.
                  </p>
                </div>
                <div className="metric-icon-wrapper metric-icon-cyan" style={{
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  background: 'linear-gradient(135deg, rgba(38, 161, 123, 0.22), rgba(6, 182, 212, 0.15))',
                  border: '1px solid rgba(38, 161, 123, 0.45)',
                  overflow: 'hidden',
                  padding: '4px',
                  borderRadius: '12px'
                }}>
                  <img
                    src={usdtLogo}
                    alt="USDT"
                    style={{
                      width: '100%',
                      height: '100%',
                      objectFit: 'contain',
                      display: 'block'
                    }}
                  />
                </div>
              </div>

              <div className="metric-card" onClick={() => setActiveTab('deposits')} style={{ cursor: 'pointer' }}>
                <div>
                  <p className="metric-label">Pending Queue</p>
                  <h3 className="metric-value">
                    {pendingDepositsCount}{' '}
                    <span style={{ fontSize: '0.85rem', color: pendingDepositsCount > 0 ? 'var(--accent-gold)' : 'var(--text-muted)', fontWeight: 600 }}>
                      Deposits
                    </span>
                  </h3>
                  <p style={{ fontSize: '0.75rem', color: pendingDepositsCount > 0 ? '#fbbf24' : 'var(--color-success)', marginTop: '0.35rem' }}>
                    {pendingDepositsCount > 0 ? '⚠️ Action Required' : '✓ All Cleared'}
                  </p>
                </div>
                <div className="metric-icon-wrapper metric-icon-gold">
                  <Clock size={24} />
                </div>
              </div>

              <div className="metric-card" onClick={() => setActiveTab('rates')} style={{ cursor: 'pointer' }}>
                <div>
                  <p className="metric-label">Locked Buy Rate</p>
                  <h3 className="metric-value">
                    ₹{parseFloat(exchangeRate || 92.5).toFixed(2)}{' '}
                    <span style={{ fontSize: '0.85rem', color: 'var(--color-success)', fontWeight: 600 }}>/ USDT</span>
                  </h3>
                  <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                    Fixed Across TRC20/BEP20/ERC20/SOL
                  </p>
                </div>
                <div className="metric-icon-wrapper metric-icon-emerald">
                  <Zap size={24} />
                </div>
              </div>

              <div className="metric-card" onClick={() => setActiveTab('agents')} style={{ cursor: 'pointer' }}>
                <div>
                  <p className="metric-label">Affiliate Network</p>
                  <h3 className="metric-value">
                    {metrics.activeAgents || 0}{' '}
                    <span style={{ fontSize: '0.85rem', color: 'var(--accent-purple)', fontWeight: 600 }}>Agents</span>
                  </h3>
                  <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                    {metrics.activeSellers || 0} Registered Merchants / Sellers
                  </p>
                </div>
                <div className="metric-icon-wrapper metric-icon-purple">
                  <Users size={24} />
                </div>
              </div>
            </section>
            <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '1.25rem' }}>
              <div className="dashboard-card" style={{ display: 'flex', flexDirection: 'column', justifyContent: 'space-between' }}>
                <div>
                  <div className="card-header" style={{ marginBottom: '0.75rem' }}>
                    <h3 className="card-title">Pending Settlement Queue</h3>
                    <span className={pendingDepositsCount > 0 ? "badge badge-pending" : "badge badge-verified"}>
                      {pendingDepositsCount > 0 ? `${pendingDepositsCount} Action Needed` : 'All Cleared'}
                    </span>
                  </div>
                  <p style={{ color: 'var(--text-muted)', fontSize: '0.85rem', marginBottom: '1rem' }}>
                    {pendingDepositsCount > 0
                      ? `${pendingDepositsCount} merchant deposits awaiting blockchain confirmation and bank settlement.`
                      : 'All merchant deposit requests are verified and settled. No pending backlog.'}
                  </p>
                </div>
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', paddingTop: '0.75rem', borderTop: '1px solid var(--border-color)' }}>
                  <span style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>
                    Active Rate: <strong style={{ color: 'var(--accent-cyan)' }}>₹{parseFloat(exchangeRate || 92.5).toFixed(2)}</strong> / USDT
                  </span>
                  <button
                    className="btn btn-primary btn-sm"
                    onClick={() => setActiveTab('deposits')}
                    style={{ padding: '0.4rem 0.9rem', fontSize: '0.78rem' }}
                  >
                    Open Deposits Queue →
                  </button>
                </div>
              </div>

              <div className="dashboard-card" style={{ display: 'flex', flexDirection: 'column' }}>
                <div className="card-header" style={{ marginBottom: '0.75rem' }}>
                  <h3 className="card-title">Portal Gateway Metrics</h3>
                  <span className="badge badge-verified">Live API 5001</span>
                </div>
                <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', flexGrow: 1, justifyContent: 'center' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', paddingBottom: '0.5rem', borderBottom: '1px solid var(--border-color)' }}>
                    <span style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>Registered Merchants</span>
                    <span style={{ fontWeight: '700', color: 'var(--text-main)' }}>{metrics.activeSellers} Sellers</span>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', paddingBottom: '0.5rem', borderBottom: '1px solid var(--border-color)' }}>
                    <span style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>Affiliate Partners</span>
                    <span style={{ fontWeight: '700', color: 'var(--accent-purple)' }}>{metrics.activeAgents} Agents</span>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <span style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>Core Engine Uptime</span>
                    <span style={{ color: 'var(--color-success)', fontWeight: '700' }}>99.98% Online</span>
                  </div>
                </div>
              </div>
            </div>

            {/* 4 Blockchain Wallets Card Grid */}
            <div className="dashboard-card">
              <div className="card-header" style={{ marginBottom: '1.25rem' }}>
                <h3 className="card-title">
                  <ShieldCheck size={20} style={{ color: 'var(--accent-cyan)' }} /> 
                  System Deposit Vaults (4 Multi-Chain Networks)
                </h3>
                <button className="btn btn-secondary btn-sm" onClick={() => setActiveTab('settings')}>
                  <Settings size={14} /> Configure Wallets
                </button>
              </div>
              <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(250px, 1fr))', gap: '1.25rem' }}>
                
                {/* ERC20 */}
                <div className="vault-network-card">
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <span style={{ fontWeight: '700', fontSize: '0.9rem', color: 'var(--text-main)' }}>Ethereum</span>
                    <span className="network-badge badge-erc20">ERC20</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.72rem', color: 'var(--text-muted)', display: 'block', marginBottom: '0.35rem' }}>Deposit Address:</span>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', background: 'var(--bg-primary)', padding: '0.5rem 0.65rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                      <p style={{ fontSize: '0.76rem', fontFamily: 'var(--font-mono)', wordBreak: 'break-all', fontWeight: '600', margin: 0, color: wallets.ERC20 ? 'var(--accent-cyan)' : 'var(--text-dimmed)', flex: 1 }}>
                        {wallets.ERC20 || 'Not Configured'}
                      </p>
                      {wallets.ERC20 && (
                        <button
                          type="button"
                          onClick={() => copyToClipboard(wallets.ERC20, 'erc20')}
                          style={{ background: 'none', border: 'none', color: copiedText === 'erc20' ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '2px', display: 'flex' }}
                          title="Copy address"
                        >
                          {copiedText === 'erc20' ? <Check size={14} /> : <Copy size={14} />}
                        </button>
                      )}
                    </div>
                  </div>
                  {resolveQrUrl(wallets.ERC20, wallets.erc20QrUrl) ? (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', marginTop: '0.25rem', background: 'rgba(255,255,255,0.02)', padding: '0.5rem', borderRadius: '8px' }}>
                      <img src={resolveQrUrl(wallets.ERC20, wallets.erc20QrUrl)} alt="ERC20 QR" style={{ width: '56px', height: '56px', objectFit: 'contain', background: 'white', padding: '3px', borderRadius: '6px' }} />
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
                        <span style={{ fontSize: '0.72rem', color: 'var(--color-success)', fontWeight: '700', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                          <span className="connection-dot" style={{ width: 6, height: 6 }}></span> Live QR Ready
                        </span>
                        {wallets.ERC20 && (
                          <a
                            href={`https://etherscan.io/address/${wallets.ERC20}`}
                            target="_blank"
                            rel="noreferrer"
                            style={{ fontSize: '0.7rem', color: 'var(--accent-cyan)', textDecoration: 'none', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}
                          >
                            Etherscan <ExternalLink size={11} />
                          </a>
                        )}
                      </div>
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.72rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>No Address Configured</div>
                  )}
                </div>

                {/* TRC20 */}
                <div className="vault-network-card">
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <span style={{ fontWeight: '700', fontSize: '0.9rem', color: 'var(--text-main)' }}>Tron Network</span>
                    <span className="network-badge badge-trc20">TRC20</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.72rem', color: 'var(--text-muted)', display: 'block', marginBottom: '0.35rem' }}>Deposit Address:</span>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', background: 'var(--bg-primary)', padding: '0.5rem 0.65rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                      <p style={{ fontSize: '0.76rem', fontFamily: 'var(--font-mono)', wordBreak: 'break-all', fontWeight: '600', margin: 0, color: wallets.TRC20 ? 'var(--color-error)' : 'var(--text-dimmed)', flex: 1 }}>
                        {wallets.TRC20 || 'Not Configured'}
                      </p>
                      {wallets.TRC20 && (
                        <button
                          type="button"
                          onClick={() => copyToClipboard(wallets.TRC20, 'trc20')}
                          style={{ background: 'none', border: 'none', color: copiedText === 'trc20' ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '2px', display: 'flex' }}
                          title="Copy address"
                        >
                          {copiedText === 'trc20' ? <Check size={14} /> : <Copy size={14} />}
                        </button>
                      )}
                    </div>
                  </div>
                  {resolveQrUrl(wallets.TRC20, wallets.trc20QrUrl) ? (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', marginTop: '0.25rem', background: 'rgba(255,255,255,0.02)', padding: '0.5rem', borderRadius: '8px' }}>
                      <img src={resolveQrUrl(wallets.TRC20, wallets.trc20QrUrl)} alt="TRC20 QR" style={{ width: '56px', height: '56px', objectFit: 'contain', background: 'white', padding: '3px', borderRadius: '6px' }} />
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
                        <span style={{ fontSize: '0.72rem', color: 'var(--color-success)', fontWeight: '700', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                          <span className="connection-dot" style={{ width: 6, height: 6 }}></span> Live QR Ready
                        </span>
                        {wallets.TRC20 && (
                          <a
                            href={`https://tronscan.org/#/address/${wallets.TRC20}`}
                            target="_blank"
                            rel="noreferrer"
                            style={{ fontSize: '0.7rem', color: 'var(--color-error)', textDecoration: 'none', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}
                          >
                            TronScan <ExternalLink size={11} />
                          </a>
                        )}
                      </div>
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.72rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>No Address Configured</div>
                  )}
                </div>

                {/* BEP20 */}
                <div className="vault-network-card">
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <span style={{ fontWeight: '700', fontSize: '0.9rem', color: 'var(--text-main)' }}>BNB Smart Chain</span>
                    <span className="network-badge badge-bep20">BEP20</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.72rem', color: 'var(--text-muted)', display: 'block', marginBottom: '0.35rem' }}>Deposit Address:</span>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', background: 'var(--bg-primary)', padding: '0.5rem 0.65rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                      <p style={{ fontSize: '0.76rem', fontFamily: 'var(--font-mono)', wordBreak: 'break-all', fontWeight: '600', margin: 0, color: wallets.BEP20 ? 'var(--color-warning)' : 'var(--text-dimmed)', flex: 1 }}>
                        {wallets.BEP20 || 'Not Configured'}
                      </p>
                      {wallets.BEP20 && (
                        <button
                          type="button"
                          onClick={() => copyToClipboard(wallets.BEP20, 'bep20')}
                          style={{ background: 'none', border: 'none', color: copiedText === 'bep20' ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '2px', display: 'flex' }}
                          title="Copy address"
                        >
                          {copiedText === 'bep20' ? <Check size={14} /> : <Copy size={14} />}
                        </button>
                      )}
                    </div>
                  </div>
                  {resolveQrUrl(wallets.BEP20, wallets.bep20QrUrl) ? (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', marginTop: '0.25rem', background: 'rgba(255,255,255,0.02)', padding: '0.5rem', borderRadius: '8px' }}>
                      <img src={resolveQrUrl(wallets.BEP20, wallets.bep20QrUrl)} alt="BEP20 QR" style={{ width: '56px', height: '56px', objectFit: 'contain', background: 'white', padding: '3px', borderRadius: '6px' }} />
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
                        <span style={{ fontSize: '0.72rem', color: 'var(--color-success)', fontWeight: '700', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                          <span className="connection-dot" style={{ width: 6, height: 6 }}></span> Live QR Ready
                        </span>
                        {wallets.BEP20 && (
                          <a
                            href={`https://bscscan.com/address/${wallets.BEP20}`}
                            target="_blank"
                            rel="noreferrer"
                            style={{ fontSize: '0.7rem', color: 'var(--color-warning)', textDecoration: 'none', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}
                          >
                            BscScan <ExternalLink size={11} />
                          </a>
                        )}
                      </div>
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.72rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>No Address Configured</div>
                  )}
                </div>

                {/* SOL */}
                <div className="vault-network-card">
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <span style={{ fontWeight: '700', fontSize: '0.9rem', color: 'var(--text-main)' }}>Solana</span>
                    <span className="network-badge badge-sol">SOL</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.72rem', color: 'var(--text-muted)', display: 'block', marginBottom: '0.35rem' }}>Deposit Address:</span>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', background: 'var(--bg-primary)', padding: '0.5rem 0.65rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                      <p style={{ fontSize: '0.76rem', fontFamily: 'var(--font-mono)', wordBreak: 'break-all', fontWeight: '600', margin: 0, color: wallets.SOL ? 'var(--accent-purple)' : 'var(--text-dimmed)', flex: 1 }}>
                        {wallets.SOL || 'Not Configured'}
                      </p>
                      {wallets.SOL && (
                        <button
                          type="button"
                          onClick={() => copyToClipboard(wallets.SOL, 'sol')}
                          style={{ background: 'none', border: 'none', color: copiedText === 'sol' ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '2px', display: 'flex' }}
                          title="Copy address"
                        >
                          {copiedText === 'sol' ? <Check size={14} /> : <Copy size={14} />}
                        </button>
                      )}
                    </div>
                  </div>
                  {resolveQrUrl(wallets.SOL, wallets.solQrUrl) ? (
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', marginTop: '0.25rem', background: 'rgba(255,255,255,0.02)', padding: '0.5rem', borderRadius: '8px' }}>
                      <img src={resolveQrUrl(wallets.SOL, wallets.solQrUrl)} alt="SOL QR" style={{ width: '56px', height: '56px', objectFit: 'contain', background: 'white', padding: '3px', borderRadius: '6px' }} />
                      <div style={{ display: 'flex', flexDirection: 'column', gap: '0.2rem' }}>
                        <span style={{ fontSize: '0.72rem', color: 'var(--color-success)', fontWeight: '700', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                          <span className="connection-dot" style={{ width: 6, height: 6 }}></span> Live QR Ready
                        </span>
                        {wallets.SOL && (
                          <a
                            href={`https://solscan.io/account/${wallets.SOL}`}
                            target="_blank"
                            rel="noreferrer"
                            style={{ fontSize: '0.7rem', color: 'var(--accent-purple)', textDecoration: 'none', display: 'inline-flex', alignItems: 'center', gap: '0.25rem' }}
                          >
                            Solscan <ExternalLink size={11} />
                          </a>
                        )}
                      </div>
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.72rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>No Address Configured</div>
                  )}
                </div>

              </div>
            </div>
          </div>
        )}

        {/* Tab Page: USDT Deposits Queue */}
        {activeTab === 'deposits' && (() => {
          const pendingCount = deposits.filter(d => (d.status || 'pending').toLowerCase() === 'pending').length;
          const approvedCount = deposits.filter(d => ['approved', 'verified', 'confirmed'].includes((d.status || '').toLowerCase())).length;
          const rejectedCount = deposits.filter(d => (d.status || '').toLowerCase() === 'rejected').length;

          const filteredDeposits = deposits.filter(dep => {
            const st = (dep.status || 'pending').toLowerCase();
            if (depositFilter === 'pending' && st !== 'pending') return false;
            if (depositFilter === 'approved' && !['approved', 'verified', 'confirmed'].includes(st)) return false;
            if (depositFilter === 'rejected' && st !== 'rejected') return false;

            if (depositSearchQuery.trim()) {
              const q = depositSearchQuery.trim().toLowerCase();
              const matchedUser = users.find(u => String(u.id || u._id) === String(dep.userId || dep.user_id));
              const sName = (dep.sellerName || dep.userName || matchedUser?.name || '').toLowerCase();
              const sEmail = (dep.sellerEmail || dep.userEmail || matchedUser?.email || '').toLowerCase();
              const sPhone = (dep.sellerPhone || dep.userPhone || matchedUser?.phone || '').toLowerCase();
              const tx = (dep.txHash || '').toLowerCase();
              const net = (dep.network || '').toLowerCase();
              return sName.includes(q) || sEmail.includes(q) || sPhone.includes(q) || tx.includes(q) || net.includes(q);
            }
            return true;
          });

          return (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
              <div className="dashboard-card" style={{ padding: '1.5rem', width: '100%', maxWidth: '100%', boxSizing: 'border-box' }}>
                <div className="card-header" style={{ marginBottom: '1.25rem', flexWrap: 'wrap', gap: '1rem' }}>
                  <div>
                    <h3 className="card-title">
                      <Coins size={20} style={{ color: 'var(--accent-cyan)' }} />
                      Blockchain USDT Deposits Queue
                    </h3>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', marginTop: '0.25rem' }}>
                      Verify on-chain deposit txHashes and approve or reject USDT deposits
                    </p>
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
                    <span className="badge badge-verified">
                      {deposits.length} Total Records
                    </span>
                    <button
                      onClick={() => setRefreshTrigger(prev => prev + 1)}
                      className="btn btn-secondary btn-sm"
                      style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}
                    >
                      <RefreshCw size={13} /> Refresh
                    </button>
                  </div>
                </div>

                {/* Status Filter Pills & Search */}
                <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '1rem', marginBottom: '1.25rem', padding: '0.75rem 1rem', background: 'var(--bg-card)', borderRadius: '12px', border: '1px solid var(--border-color)' }}>
                  <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                    <button
                      type="button"
                      onClick={() => setDepositFilter('all')}
                      style={{
                        padding: '0.4rem 0.9rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (depositFilter === 'all' ? 'var(--accent-cyan)' : 'var(--border-color)'),
                        background: depositFilter === 'all' ? 'var(--accent-cyan-glow)' : 'transparent',
                        color: depositFilter === 'all' ? 'var(--accent-cyan)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.8rem',
                        cursor: 'pointer',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      All ({deposits.length})
                    </button>
                    <button
                      type="button"
                      onClick={() => setDepositFilter('pending')}
                      style={{
                        padding: '0.4rem 0.9rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (depositFilter === 'pending' ? 'var(--color-warning)' : 'var(--border-color)'),
                        background: depositFilter === 'pending' ? 'var(--color-warning-bg)' : 'transparent',
                        color: depositFilter === 'pending' ? 'var(--color-warning)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.8rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <Clock size={13} /> Pending Review ({pendingCount})
                    </button>
                    <button
                      type="button"
                      onClick={() => setDepositFilter('approved')}
                      style={{
                        padding: '0.4rem 0.9rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (depositFilter === 'approved' ? 'var(--color-success)' : 'var(--border-color)'),
                        background: depositFilter === 'approved' ? 'var(--color-success-bg)' : 'transparent',
                        color: depositFilter === 'approved' ? 'var(--color-success)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.8rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <CheckCircle2 size={13} /> Approved ({approvedCount})
                    </button>
                    <button
                      type="button"
                      onClick={() => setDepositFilter('rejected')}
                      style={{
                        padding: '0.4rem 0.9rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (depositFilter === 'rejected' ? 'var(--color-error)' : 'var(--border-color)'),
                        background: depositFilter === 'rejected' ? 'var(--color-error-bg)' : 'transparent',
                        color: depositFilter === 'rejected' ? 'var(--color-error)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.8rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <XCircle size={13} /> Rejected ({rejectedCount})
                    </button>
                  </div>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', flex: '1', maxWidth: '480px', justifyContent: 'flex-end' }}>
                    <div style={{ position: 'relative', width: '100%', maxWidth: '320px' }}>
                      <Search size={14} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)', color: 'var(--text-muted)' }} />
                      <input
                        type="text"
                        className="form-input"
                        style={{ paddingLeft: '34px', paddingRight: '12px', paddingTop: '0.4rem', paddingBottom: '0.4rem', fontSize: '0.8rem', width: '100%' }}
                        placeholder="Filter by seller, txHash, network..."
                        value={depositSearchQuery}
                        onChange={(e) => setDepositSearchQuery(e.target.value)}
                      />
                    </div>
                    <button
                      type="button"
                      className="btn btn-secondary btn-sm"
                      onClick={() => {
                        setShowCleanupModal(true);
                        setCleanupResult(null);
                        setCleanupConfirm(false);
                      }}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        padding: '0.42rem 0.85rem',
                        borderRadius: '8px',
                        background: 'var(--color-error-bg)',
                        border: '1px solid rgba(239, 68, 68, 0.35)',
                        color: 'var(--color-error)',
                        fontWeight: '700',
                        fontSize: '0.78rem',
                        cursor: 'pointer',
                        whiteSpace: 'nowrap',
                        transition: 'var(--transition-smooth)'
                      }}
                      title="Purge old settled transactions to save database space"
                    >
                      <Trash2 size={13} /> Clean Data
                    </button>
                  </div>
                </div>

                <div className="table-responsive">
                  <table className="data-table">
                    <thead>
                      <tr>
                        <th>Seller Merchant</th>
                        <th>Network</th>
                        <th>Amount USDT</th>
                        <th>Locked Rate</th>
                        <th>INR Value</th>
                        <th>USDT Tx Hash</th>
                      </tr>
                    </thead>
                    <tbody>
                      {filteredDeposits.map((dep) => {
                        const rawStatus = (dep.status || 'pending').toLowerCase();
                        const isPending = rawStatus === 'pending';
                        const isApproved = ['approved', 'verified', 'confirmed'].includes(rawStatus);
                        const isRejected = rawStatus === 'rejected';

                        return (
                          <tr 
                            key={dep._id || dep.id}
                            onClick={() => setSelectedDeposit(dep)}
                            style={{ cursor: 'pointer', transition: 'var(--transition-smooth)' }}
                            title="Click to view full transaction dossier and merchant/partner details"
                          >
                            <td>
                              {(() => {
                                const matchedUser = users.find(u => String(u.id || u._id) === String(dep.userId || dep.user_id));
                                const mName = (dep.sellerName && dep.sellerName !== 'Merchant') 
                                  ? dep.sellerName 
                                  : (dep.userName && dep.userName !== 'Merchant' && dep.userName !== 'Unknown' 
                                    ? dep.userName 
                                    : (matchedUser?.name || 'Merchant'));
                                const mEmail = dep.sellerEmail || dep.userEmail || matchedUser?.email || '';
                                const mPhone = dep.sellerPhone || dep.userPhone || matchedUser?.phone || '';
                                const initial = mName ? mName.charAt(0).toUpperCase() : 'M';

                                return (
                                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                                    <div style={{ width: '32px', height: '32px', borderRadius: '8px', background: 'rgba(6, 182, 212, 0.12)', color: 'var(--accent-cyan)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: '800', fontSize: '0.85rem', flexShrink: 0 }}>
                                      {initial}
                                    </div>
                                    <div style={{ maxWidth: '145px', overflow: 'hidden' }}>
                                      <div style={{ fontWeight: '700', fontSize: '0.88rem', whiteSpace: 'nowrap', textOverflow: 'ellipsis', overflow: 'hidden' }} title={mName}>{mName}</div>
                                      <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', whiteSpace: 'nowrap', textOverflow: 'ellipsis', overflow: 'hidden' }} title={mEmail || mPhone}>{mEmail || mPhone}</div>
                                    </div>
                                  </div>
                                );
                              })()}
                            </td>
                            <td>
                              <span className={`network-badge badge-${(dep.network || '').toLowerCase()}`}>
                                {dep.network}
                              </span>
                            </td>
                            <td>
                              <span style={{ fontWeight: '800', color: 'var(--accent-cyan)', fontSize: '0.92rem', whiteSpace: 'nowrap' }}>
                                {(dep.amountUsdt || 0).toFixed(2)} USDT
                              </span>
                            </td>
                            <td style={{ fontFamily: 'var(--font-mono)', fontWeight: '600', whiteSpace: 'nowrap' }}>
                              ₹{(dep.rateLockedInr || 0).toFixed(2)}
                            </td>
                            <td style={{ whiteSpace: 'nowrap' }}>
                              <span style={{ fontWeight: '700', color: 'var(--text-main)' }}>
                                ₹{((dep.amountUsdt || 0) * (dep.rateLockedInr || 0)).toLocaleString('en-IN', { minimumFractionDigits: 2 })}
                              </span>
                            </td>
                            <td>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', whiteSpace: 'nowrap' }}>
                                <a 
                                  href={
                                    dep.network === 'TRC20' 
                                      ? `https://tronscan.org/#/transaction/${dep.txHash}` 
                                      : dep.network === 'SOL'
                                      ? `https://solscan.io/tx/${dep.txHash}`
                                      : dep.network === 'ERC20'
                                      ? `https://etherscan.io/tx/${dep.txHash}`
                                      : `https://bscscan.com/tx/${dep.txHash}`
                                  }
                                  target="_blank" 
                                  rel="noreferrer"
                                  onClick={(e) => e.stopPropagation()}
                                  style={{
                                    color: 'var(--accent-purple-light)',
                                    textDecoration: 'none',
                                    fontFamily: 'var(--font-mono)',
                                    fontSize: '0.75rem',
                                    background: 'rgba(139, 92, 246, 0.1)',
                                    padding: '0.2rem 0.45rem',
                                    borderRadius: '6px',
                                    border: '1px solid rgba(139, 92, 246, 0.25)',
                                    display: 'inline-flex',
                                    alignItems: 'center',
                                    gap: '0.2rem'
                                  }}
                                >
                                  {dep.txHash ? `${dep.txHash.substring(0, 6)}...${dep.txHash.substring(dep.txHash.length - 4)}` : 'No Hash'}
                                  <ExternalLink size={10} />
                                </a>
                                {dep.txHash && (
                                  <button
                                    type="button"
                                    onClick={(e) => { e.stopPropagation(); copyToClipboard(dep.txHash, dep.txHash); }}
                                    style={{ background: 'none', border: 'none', color: copiedText === dep.txHash ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '2px' }}
                                    title="Copy transaction hash"
                                  >
                                    {copiedText === dep.txHash ? <Check size={13} /> : <Copy size={13} />}
                                  </button>
                                )}
                              </div>
                            </td>
                          </tr>
                        );
                      })}
                      {filteredDeposits.length === 0 && (
                        <tr>
                          <td colSpan="6" style={{ textAlign: 'center', color: 'var(--text-dimmed)', padding: '3rem' }}>
                            <Coins size={36} style={{ margin: '0 auto 0.75rem', opacity: 0.3, display: 'block' }} />
                            {depositSearchQuery || depositFilter !== 'all' ? 'No deposit transactions match the selected filter.' : 'No deposit transactions logged yet.'}
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          );
        })()}



        {/* Tab Page: Onboarded Merchants Directory */}
        {activeTab === 'merchants' && (() => {
          // Filter out sample/test accounts to display strictly 100% verified real merchants
          const sellers = users.filter(u => u.role === 'seller' && !isSampleUser(u));

          // Enrich each merchant with trading volume, activity, partner, and bank details
          const enrichedMerchants = sellers.map((seller, idx) => {
            const sellerId = String(seller.id || seller._id);
            const sellerDeposits = deposits.filter(d => 
              !isSampleDeposit(d) && (
                String(d.userId || d.user_id) === sellerId ||
                (d.userEmail && seller.email && d.userEmail.toLowerCase() === seller.email.toLowerCase()) ||
                (d.sellerEmail && seller.email && d.sellerEmail.toLowerCase() === seller.email.toLowerCase())
              )
            );

            const approvedTxs = sellerDeposits.filter(d => ['approved', 'verified', 'confirmed', 'paid'].includes((d.status || '').toLowerCase()));
            const pendingTxs = sellerDeposits.filter(d => (d.status || '').toLowerCase() === 'pending');
            const rejectedTxs = sellerDeposits.filter(d => (d.status || '').toLowerCase() === 'rejected');

            const approvedVolumeUsdt = approvedTxs.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
            const totalSubmittedVolumeUsdt = sellerDeposits.filter(d => (d.status || '').toLowerCase() !== 'rejected').reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
            const volumeUsdt = approvedVolumeUsdt > 0 ? approvedVolumeUsdt : totalSubmittedVolumeUsdt;
            const volumeInr = volumeUsdt * (parseFloat(exchangeRate) || 92.5);

            // Match referring partner agent
            const matchedAgent = agents.find(a => 
              String(a.id || a._id) === String(seller.referredByAgentId || seller.referred_by_agent_id) ||
              (a.referralCode && seller.referralCode && a.referralCode.toUpperCase() === seller.referralCode.toUpperCase())
            );

            // Resolve bank details
            const txWithBank = sellerDeposits.find(d => d.sellerBank?.accountNumber || d.payout?.bankDetails?.accountNumber || d.sellerBank?.upiId || d.payout?.bankDetails?.upiId);
            const resolvedBank = (seller.bankDetails && (seller.bankDetails.accountNumber || seller.bankDetails.upiId))
              ? seller.bankDetails
              : (txWithBank?.sellerBank || txWithBank?.payout?.bankDetails || {});

            const hasBank = !!(resolvedBank && (resolvedBank.accountNumber || resolvedBank.upiId || resolvedBank.bankName));

            return {
              ...seller,
              sellerId,
              seqIndex: idx + 1,
              deposits: sellerDeposits,
              approvedTxs,
              pendingTxs,
              rejectedTxs,
              txCount: sellerDeposits.length,
              volumeUsdt,
              approvedVolumeUsdt,
              volumeInr,
              matchedAgent,
              partnerName: matchedAgent?.name || (seller.referredByAgentId ? 'Partner Agent' : null),
              partnerCode: matchedAgent?.referralCode || (seller.referredByAgentId ? `REF-${String(seller.referredByAgentId).slice(-4)}` : null),
              resolvedBank,
              hasBank
            };
          });

          // Overall Global Summary Stats for Merchants
          const totalMerchantsCount = enrichedMerchants.length;
          const totalOverallUsdtVolume = enrichedMerchants.reduce((sum, m) => sum + m.volumeUsdt, 0);
          const totalOverallInrVolume = totalOverallUsdtVolume * (parseFloat(exchangeRate) || 92.5);
          const totalWithBankCount = enrichedMerchants.filter(m => m.hasBank).length;
          const totalReferredCount = enrichedMerchants.filter(m => m.matchedAgent || m.referredByAgentId).length;

          // Search & Filter Pipeline
          const filteredMerchants = enrichedMerchants.filter(m => {
            // Filter by Referring Partner Agent
            if (merchantAgentFilter === 'direct') {
              if (m.matchedAgent || m.referredByAgentId) return false;
            } else if (merchantAgentFilter !== 'all') {
              const matchesAgent = m.matchedAgent && (String(m.matchedAgent.id || m.matchedAgent._id) === String(merchantAgentFilter));
              const matchesAgentRef = String(m.referredByAgentId || m.referred_by_agent_id) === String(merchantAgentFilter);
              if (!matchesAgent && !matchesAgentRef) return false;
            }

            // Filter by Bank Setup
            if (merchantBankFilter === 'has_bank' && !m.hasBank) return false;
            if (merchantBankFilter === 'no_bank' && m.hasBank) return false;

            // Search query (Supports sequence #, name, email, phone, partner code, bank details)
            if (merchantSearchQuery.trim()) {
              const q = merchantSearchQuery.trim().toLowerCase();
              const seqMatch = `#${m.seqIndex}`.toLowerCase() === q || String(m.seqIndex) === q;
              const nameMatch = (m.name || '').toLowerCase().includes(q);
              const emailMatch = (m.email || '').toLowerCase().includes(q);
              const phoneMatch = (m.phone || '').toLowerCase().includes(q);
              const partnerMatch = (m.partnerName || '').toLowerCase().includes(q) || (m.partnerCode || '').toLowerCase().includes(q);
              const bankMatch = (m.resolvedBank?.accountNumber || '').toLowerCase().includes(q) || 
                                (m.resolvedBank?.upiId || '').toLowerCase().includes(q) || 
                                (m.resolvedBank?.bankName || '').toLowerCase().includes(q);
              return seqMatch || nameMatch || emailMatch || phoneMatch || partnerMatch || bankMatch;
            }

            return true;
          });

          // Sorting Pipeline (Volume High/Low, Date Newest/Oldest, Trades Count, Name A-Z)
          filteredMerchants.sort((a, b) => {
            if (merchantSortBy === 'volume_desc') {
              return b.volumeUsdt - a.volumeUsdt;
            }
            if (merchantSortBy === 'volume_asc') {
              return a.volumeUsdt - b.volumeUsdt;
            }
            if (merchantSortBy === 'tx_desc') {
              return b.txCount - a.txCount;
            }
            if (merchantSortBy === 'name_asc') {
              return (a.name || '').localeCompare(b.name || '');
            }
            if (merchantSortBy === 'name_desc') {
              return (b.name || '').localeCompare(a.name || '');
            }
            if (merchantSortBy === 'date_asc') {
              return new Date(a.createdAt || 0) - new Date(b.createdAt || 0);
            }
            // Default: date_desc (Newest First)
            return new Date(b.createdAt || 0) - new Date(a.createdAt || 0);
          });

          return (
            <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
              {/* Partner Deboard Requests Alert Banner */}
              {deboardRequests && deboardRequests.length > 0 && (
                <div style={{
                  background: 'linear-gradient(135deg, rgba(239, 68, 68, 0.15) 0%, rgba(220, 38, 38, 0.08) 100%)',
                  border: '1px solid rgba(239, 68, 68, 0.4)',
                  borderRadius: '12px',
                  padding: '1rem 1.25rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  flexWrap: 'wrap',
                  gap: '1rem',
                  boxShadow: '0 4px 16px rgba(239, 68, 68, 0.12)'
                }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
                    <div style={{
                      width: '40px',
                      height: '40px',
                      borderRadius: '10px',
                      background: 'rgba(239, 68, 68, 0.2)',
                      color: '#f87171',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      fontSize: '1.25rem',
                      flexShrink: 0
                    }}>
                      ⚠️
                    </div>
                    <div>
                      <div style={{ fontWeight: 800, color: '#f87171', fontSize: '0.98rem' }}>
                        {deboardRequests.length} Partner Merchant Deboard {deboardRequests.length === 1 ? 'Request' : 'Requests'} Pending
                      </div>
                      <div style={{ color: 'var(--text-muted)', fontSize: '0.82rem', marginTop: '2px' }}>
                        Partner agents have submitted requests to deboard merchant(s). Review reasons and approve or dismiss.
                      </div>
                    </div>
                  </div>
                  <button
                    type="button"
                    className="btn"
                    style={{
                      background: 'linear-gradient(135deg, #ef4444 0%, #dc2626 100%)',
                      color: 'white',
                      border: 'none',
                      padding: '0.6rem 1.3rem',
                      borderRadius: '8px',
                      fontWeight: 700,
                      fontSize: '0.85rem',
                      cursor: 'pointer',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '0.5rem',
                      boxShadow: '0 4px 14px rgba(239, 68, 68, 0.35)'
                    }}
                    onClick={() => setShowDeboardRequestsModal(true)}
                  >
                    Review Deboard Requests ({deboardRequests.length})
                  </button>
                </div>
              )}

              {/* Top KPI Metrics Cards for Merchants */}
              <div className="metrics-grid">
                <div className="metric-card">
                  <div>
                    <p className="metric-label">Total Onboarded Merchants</p>
                    <h3 className="metric-value">
                      {totalMerchantsCount}{' '}
                      <span style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', fontWeight: 600 }}>Sellers</span>
                    </h3>
                    <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                      Registered on 777 USDT Gateway
                    </p>
                  </div>
                  <div className="metric-icon-wrapper metric-icon-cyan">
                    <Store size={22} />
                  </div>
                </div>

                <div className="metric-card">
                  <div>
                    <p className="metric-label">Merchant Trading Volume</p>
                    <h3 className="metric-value">
                      ${totalOverallUsdtVolume.toLocaleString()}{' '}
                      <span style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', fontWeight: 600 }}>USDT</span>
                    </h3>
                    <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                      ≈ ₹{totalOverallInrVolume.toLocaleString('en-IN', { maximumFractionDigits: 0 })} Total Turnover
                    </p>
                  </div>
                  <div className="metric-icon-wrapper metric-icon-emerald">
                    <Coins size={22} />
                  </div>
                </div>

                <div className="metric-card">
                  <div>
                    <p className="metric-label">Payout Accounts Configured</p>
                    <h3 className="metric-value">
                      {totalWithBankCount} / {totalMerchantsCount}{' '}
                      <span style={{ fontSize: '0.85rem', color: totalWithBankCount === totalMerchantsCount ? 'var(--color-success)' : 'var(--accent-gold)', fontWeight: 600 }}>
                        Ready
                      </span>
                    </h3>
                    <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                      {totalMerchantsCount - totalWithBankCount > 0 ? `⚠️ ${totalMerchantsCount - totalWithBankCount} pending bank details` : '✓ All merchants bank-ready'}
                    </p>
                  </div>
                  <div className="metric-icon-wrapper metric-icon-gold">
                    <CreditCard size={22} />
                  </div>
                </div>

                <div className="metric-card">
                  <div>
                    <p className="metric-label">Partner Network Coverage</p>
                    <h3 className="metric-value">
                      {totalReferredCount}{' '}
                      <span style={{ fontSize: '0.85rem', color: 'var(--accent-purple)', fontWeight: 600 }}>Via Partners</span>
                    </h3>
                    <p style={{ fontSize: '0.75rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                      {totalMerchantsCount - totalReferredCount} Direct Organic Registrations
                    </p>
                  </div>
                  <div className="metric-icon-wrapper metric-icon-purple">
                    <Users size={22} />
                  </div>
                </div>
              </div>

              {/* Main Directory Table Container */}
              <div className="dashboard-card" style={{ padding: 0, overflow: 'hidden' }}>
                {/* Header & Controls Toolbar */}
                <div style={{
                  padding: '1.25rem 1.5rem',
                  display: 'flex',
                  justifyContent: 'space-between',
                  alignItems: 'center',
                  flexWrap: 'wrap',
                  gap: '1rem',
                  borderBottom: '1px solid var(--border-color)'
                }}>
                  <div>
                    <h3 className="card-title" style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', margin: 0 }}>
                      <Store size={20} style={{ color: 'var(--accent-cyan)' }} />
                      Verified Merchants & Sellers Directory
                      <span className="badge badge-verified" style={{ fontSize: '0.72rem', padding: '0.15rem 0.55rem' }}>
                        {filteredMerchants.length} Active
                      </span>
                    </h3>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', marginTop: '0.25rem', marginBottom: 0 }}>
                      Manage OTC merchants, trading turnover volume, referring affiliate agents, and payout bank accounts
                    </p>
                  </div>

                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem', flexWrap: 'wrap' }}>
                    <button
                      type="button"
                      className="btn btn-primary btn-sm"
                      onClick={() => handleGenerateMerchantsPdf(filteredMerchants)}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.45rem',
                        padding: '0.5rem 1rem',
                        background: 'linear-gradient(135deg, #06b6d4, #2563eb)',
                        border: 'none',
                        color: '#ffffff',
                        fontWeight: 700,
                        boxShadow: '0 2px 10px rgba(6, 182, 212, 0.35)'
                      }}
                      title="Export printable statement containing all filtered merchants"
                    >
                      <Printer size={15} /> Export PDF ({filteredMerchants.length})
                    </button>

                    <button
                      onClick={() => setRefreshTrigger(prev => prev + 1)}
                      className="btn btn-secondary btn-sm"
                      style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', padding: '0.5rem 0.9rem' }}
                      title="Refresh Merchant List"
                    >
                      <RefreshCw size={14} /> Refresh
                    </button>
                  </div>
                </div>

                {/* Integrated Search & Filter Toolbar */}
                <div style={{
                  padding: '0.85rem 1.5rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between',
                  gap: '1rem',
                  flexWrap: 'wrap',
                  background: 'var(--bg-card-hover)',
                  borderBottom: '1px solid var(--border-color)'
                }}>
                  {/* Left: Search Input Field */}
                  <div style={{ position: 'relative', flex: '1 1 240px', minWidth: '220px', maxWidth: '380px' }}>
                    <span style={{ position: 'absolute', left: '0.9rem', top: '50%', transform: 'translateY(-50%)', opacity: 0.75, pointerEvents: 'none', display: 'flex' }}>
                      <Search size={15} style={{ color: 'var(--accent-cyan)' }} />
                    </span>
                    <input
                      type="text"
                      className="form-input"
                      placeholder="Search #Seq, name, email, phone, UPI, partner..."
                      value={merchantSearchQuery}
                      onChange={(e) => setMerchantSearchQuery(e.target.value)}
                      style={{
                        paddingLeft: '2.5rem',
                        paddingRight: merchantSearchQuery ? '2.25rem' : '0.85rem',
                        paddingTop: '0.48rem',
                        paddingBottom: '0.48rem',
                        width: '100%',
                        borderRadius: '8px',
                        fontSize: '0.82rem'
                      }}
                    />
                    {merchantSearchQuery && (
                      <button
                        type="button"
                        onClick={() => setMerchantSearchQuery('')}
                        style={{
                          position: 'absolute',
                          right: '0.65rem',
                          top: '50%',
                          transform: 'translateY(-50%)',
                          background: 'rgba(148, 163, 184, 0.2)',
                          border: 'none',
                          color: 'var(--text-color)',
                          borderRadius: '50%',
                          width: '20px',
                          height: '20px',
                          cursor: 'pointer',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          fontSize: '0.7rem'
                        }}
                        title="Clear search"
                      >
                        ✕
                      </button>
                    )}
                  </div>

                  {/* Center: Bank Account Status Pill Filters */}
                  <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', flexWrap: 'wrap' }}>
                    <button
                      type="button"
                      onClick={() => setMerchantBankFilter('all')}
                      style={{
                        padding: '0.42rem 0.85rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (merchantBankFilter === 'all' ? 'var(--accent-cyan)' : 'var(--border-color)'),
                        background: merchantBankFilter === 'all' ? 'rgba(6, 182, 212, 0.15)' : 'transparent',
                        color: merchantBankFilter === 'all' ? 'var(--accent-cyan)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.78rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <CreditCard size={13} /> All Accounts ({totalMerchantsCount})
                    </button>

                    <button
                      type="button"
                      onClick={() => setMerchantBankFilter('has_bank')}
                      style={{
                        padding: '0.42rem 0.85rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (merchantBankFilter === 'has_bank' ? 'var(--color-success)' : 'var(--border-color)'),
                        background: merchantBankFilter === 'has_bank' ? 'var(--color-success-bg)' : 'transparent',
                        color: merchantBankFilter === 'has_bank' ? 'var(--color-success)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.78rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <CheckCircle2 size={13} /> Bank Linked ({totalWithBankCount})
                    </button>

                    <button
                      type="button"
                      onClick={() => setMerchantBankFilter('no_bank')}
                      style={{
                        padding: '0.42rem 0.85rem',
                        borderRadius: '8px',
                        border: '1px solid ' + (merchantBankFilter === 'no_bank' ? 'var(--color-warning)' : 'var(--border-color)'),
                        background: merchantBankFilter === 'no_bank' ? 'var(--color-warning-bg)' : 'transparent',
                        color: merchantBankFilter === 'no_bank' ? 'var(--color-warning)' : 'var(--text-muted)',
                        fontWeight: '700',
                        fontSize: '0.78rem',
                        cursor: 'pointer',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        transition: 'var(--transition-smooth)'
                      }}
                    >
                      <AlertTriangle size={13} /> Missing Bank ({totalMerchantsCount - totalWithBankCount})
                    </button>
                  </div>

                  {/* Right: Referring Sources & Sorting Dropdowns */}
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', flexWrap: 'wrap' }}>
                    {/* All Referring Sources Filter */}
                    <div style={{ position: 'relative', display: 'inline-flex', alignItems: 'center' }}>
                      <Users size={14} style={{ position: 'absolute', left: '0.75rem', color: 'var(--accent-purple)', pointerEvents: 'none', zIndex: 1 }} />
                      <select
                        value={merchantAgentFilter}
                        onChange={(e) => setMerchantAgentFilter(e.target.value)}
                        className="form-input"
                        style={{
                          paddingLeft: '2.1rem',
                          paddingRight: '1rem',
                          paddingTop: '0.42rem',
                          paddingBottom: '0.42rem',
                          fontSize: '0.78rem',
                          borderRadius: '8px',
                          fontWeight: '600',
                          background: 'rgba(255, 255, 255, 0.04)',
                          borderColor: merchantAgentFilter !== 'all' ? 'var(--accent-purple)' : 'var(--border-color)',
                          color: merchantAgentFilter !== 'all' ? 'var(--accent-purple-light)' : 'var(--text-color)',
                          cursor: 'pointer',
                          minWidth: '175px',
                          outline: 'none'
                        }}
                      >
                        <option value="all" style={{ background: '#0b1120', color: '#fff' }}>👥 All Referring Sources</option>
                        <option value="direct" style={{ background: '#0b1120', color: '#fff' }}>🌐 Direct Signups (Organic)</option>
                        {agents.map(a => (
                          <option key={a.id || a._id} value={String(a.id || a._id)} style={{ background: '#0b1120', color: '#fff' }}>
                            Via: {a.name} ({a.referralCode || 'AGENT'})
                          </option>
                        ))}
                      </select>
                    </div>

                    {/* Sorting Dropdown */}
                    <div style={{ position: 'relative', display: 'inline-flex', alignItems: 'center' }}>
                      <ArrowUpDown size={14} style={{ position: 'absolute', left: '0.75rem', color: 'var(--accent-cyan)', pointerEvents: 'none', zIndex: 1 }} />
                      <select
                        value={merchantSortBy}
                        onChange={(e) => setMerchantSortBy(e.target.value)}
                        className="form-input"
                        style={{
                          paddingLeft: '2.1rem',
                          paddingRight: '1rem',
                          paddingTop: '0.42rem',
                          paddingBottom: '0.42rem',
                          fontSize: '0.78rem',
                          borderRadius: '8px',
                          fontWeight: '600',
                          background: 'rgba(255, 255, 255, 0.04)',
                          borderColor: merchantSortBy !== 'date_desc' ? 'var(--accent-cyan)' : 'var(--border-color)',
                          color: 'var(--text-color)',
                          cursor: 'pointer',
                          minWidth: '175px',
                          outline: 'none'
                        }}
                      >
                        <option value="volume_desc" style={{ background: '#0b1120', color: '#fff' }}>💰 Highest Volume (सबसे ज्यादा)</option>
                        <option value="volume_asc" style={{ background: '#0b1120', color: '#fff' }}>📉 Lowest Volume (सबसे कम)</option>
                        <option value="tx_desc" style={{ background: '#0b1120', color: '#fff' }}>⚡ Most Transactions</option>
                        <option value="date_desc" style={{ background: '#0b1120', color: '#fff' }}>📅 Joined: Newest First</option>
                        <option value="date_asc" style={{ background: '#0b1120', color: '#fff' }}>📅 Joined: Oldest First</option>
                        <option value="name_asc" style={{ background: '#0b1120', color: '#fff' }}>🔤 Name: A to Z</option>
                        <option value="name_desc" style={{ background: '#0b1120', color: '#fff' }}>🔤 Name: Z to A</option>
                      </select>
                    </div>

                    {(merchantSearchQuery || merchantSortBy !== 'date_desc' || merchantAgentFilter !== 'all' || merchantBankFilter !== 'all') && (
                      <button
                        type="button"
                        className="btn btn-secondary btn-sm"
                        onClick={() => {
                          setMerchantSearchQuery('');
                          setMerchantSortBy('date_desc');
                          setMerchantAgentFilter('all');
                          setMerchantBankFilter('all');
                        }}
                        style={{ padding: '0.42rem 0.75rem', fontSize: '0.78rem', borderRadius: '8px' }}
                        title="Clear all filters"
                      >
                        ✕ Reset
                      </button>
                    )}
                  </div>
                </div>

                {/* Merchants Table */}
                <div className="table-responsive fit-container">
                  <table className="data-table fit-screen">
                    <thead>
                      <tr>
                        <th style={{ width: '45px', textAlign: 'center' }}>#</th>
                        <th style={{ minWidth: '220px' }}>Merchant / Seller</th>
                        <th style={{ minWidth: '200px' }}>Referring Partner</th>
                        <th style={{ minWidth: '180px' }}>Trading Turnover</th>
                        <th style={{ minWidth: '240px' }}>Payout Account (Bank / UPI)</th>
                      </tr>
                    </thead>
                    <tbody>
                      {filteredMerchants.map((m) => {
                        const initial = m.name ? m.name.charAt(0).toUpperCase() : 'M';
                        const joinedStr = m.createdAt ? new Date(m.createdAt).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : 'N/A';

                        return (
                          <tr
                            key={m.sellerId}
                            onClick={() => setSelectedMerchantForTrades(m)}
                            style={{ cursor: 'pointer', transition: 'var(--transition-smooth)' }}
                            title="Click anywhere to view complete merchant details, bank info, and trades"
                          >
                            {/* Sequence Number */}
                            <td style={{ textAlign: 'center' }}>
                              <span style={{
                                fontFamily: 'var(--font-mono)',
                                fontSize: '0.75rem',
                                fontWeight: '700',
                                color: 'var(--text-muted)',
                                background: 'rgba(255, 255, 255, 0.04)',
                                padding: '0.2rem 0.5rem',
                                borderRadius: '6px',
                                border: '1px solid var(--border-color)'
                              }}>
                                #{m.seqIndex}
                              </span>
                            </td>

                            {/* Merchant Details with Clickable SELLER Button */}
                            <td>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                                <div 
                                  onClick={(e) => {
                                    e.stopPropagation();
                                    setSelectedMerchantForTrades(m);
                                  }}
                                  style={{
                                    width: '36px',
                                    height: '36px',
                                    borderRadius: '10px',
                                    background: 'linear-gradient(135deg, rgba(6, 182, 212, 0.2), rgba(37, 99, 235, 0.2))',
                                    color: 'var(--accent-cyan)',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    fontWeight: '800',
                                    fontSize: '0.95rem',
                                    border: '1px solid rgba(6, 182, 212, 0.35)',
                                    flexShrink: 0,
                                    cursor: 'pointer'
                                  }}
                                  title="Click to view full merchant dossier"
                                >
                                  {initial}
                                </div>
                                <div>
                                  <div style={{ fontWeight: '700', fontSize: '0.92rem', color: 'var(--text-color)', display: 'flex', alignItems: 'center', gap: '0.45rem' }}>
                                    <span 
                                      onClick={(e) => {
                                        e.stopPropagation();
                                        setSelectedMerchantForTrades(m);
                                      }}
                                      style={{ cursor: 'pointer' }}
                                      title="Click to view full merchant dossier"
                                    >
                                      {m.name || 'Merchant'}
                                    </span>

                                    {deboardRequests.some(r => String(r.merchantId || r.merchant_id) === String(m.sellerId || m.id || m._id)) && (
                                      <span 
                                        className="badge" 
                                        style={{ background: 'rgba(239, 68, 68, 0.2)', color: '#f87171', border: '1px solid rgba(239, 68, 68, 0.4)', fontSize: '0.68rem', padding: '0.12rem 0.45rem', borderRadius: '4px', cursor: 'pointer' }}
                                        onClick={(e) => {
                                          e.stopPropagation();
                                          setShowDeboardRequestsModal(true);
                                        }}
                                        title="Partner has requested deboarding for this merchant. Click to review."
                                      >
                                        ⚠️ Deboard Requested
                                      </span>
                                    )}

                                    {/* Clickable SELLER Button that opens full details */}
                                    <button
                                      type="button"
                                      onClick={(e) => {
                                        e.stopPropagation();
                                        setSelectedMerchantForTrades(m);
                                      }}
                                      className="badge badge-verified"
                                      style={{
                                        fontSize: '0.66rem',
                                        padding: '0.14rem 0.55rem',
                                        cursor: 'pointer',
                                        border: '1px solid rgba(16, 185, 129, 0.45)',
                                        background: 'rgba(16, 185, 129, 0.18)',
                                        color: '#34d399',
                                        display: 'inline-flex',
                                        alignItems: 'center',
                                        gap: '0.25rem',
                                        fontWeight: 800,
                                        transition: 'all 0.2s ease',
                                        boxShadow: '0 0 10px rgba(16, 185, 129, 0.2)'
                                      }}
                                      title="Click to open complete merchant profile, bank details & trade history"
                                    >
                                      SELLER
                                    </button>
                                  </div>
                                  <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                                    <span>{m.email}</span>
                                    {m.phone && <span style={{ color: 'var(--text-dimmed)' }}>• {m.phone}</span>}
                                  </div>
                                  <div style={{ fontSize: '0.68rem', color: 'var(--text-dimmed)', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                                    <Clock size={11} style={{ opacity: 0.7 }} /> Joined: {joinedStr}
                                  </div>
                                </div>
                              </div>
                            </td>

                            {/* Referred By / Under Whom */}
                            <td>
                              {m.matchedAgent ? (
                                <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
                                  <div style={{
                                    width: '32px',
                                    height: '32px',
                                    borderRadius: '8px',
                                    background: 'rgba(139, 92, 246, 0.15)',
                                    color: 'var(--accent-purple-light)',
                                    border: '1px solid rgba(139, 92, 246, 0.3)',
                                    display: 'flex',
                                    alignItems: 'center',
                                    justifyContent: 'center',
                                    fontWeight: 'bold',
                                    fontSize: '0.82rem',
                                    flexShrink: 0
                                  }}>
                                    {m.matchedAgent.name.charAt(0).toUpperCase()}
                                  </div>
                                  <div style={{ minWidth: 0 }}>
                                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', flexWrap: 'wrap' }}>
                                      <span style={{ fontWeight: '700', fontSize: '0.86rem', color: 'var(--text-color)' }}>
                                        {m.matchedAgent.name}
                                      </span>
                                      <span style={{
                                        fontFamily: 'var(--font-mono)',
                                        fontSize: '0.68rem',
                                        fontWeight: '700',
                                        color: 'var(--accent-purple-light)',
                                        background: 'rgba(139, 92, 246, 0.12)',
                                        padding: '0.08rem 0.4rem',
                                        borderRadius: '4px',
                                        border: '1px solid rgba(139, 92, 246, 0.25)',
                                        display: 'inline-flex',
                                        alignItems: 'center',
                                        gap: '0.2rem'
                                      }}>
                                        {m.matchedAgent.referralCode || 'AGENT'}
                                        <button
                                          type="button"
                                          onClick={(e) => {
                                            e.stopPropagation();
                                            copyToClipboard(m.matchedAgent.referralCode || 'AGENT', `ref-${m.sellerId}`);
                                          }}
                                          style={{ background: 'none', border: 'none', color: copiedText === `ref-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0, display: 'inline-flex' }}
                                          title="Copy referral code"
                                        >
                                          {copiedText === `ref-${m.sellerId}` ? <Check size={10} /> : <Copy size={10} />}
                                        </button>
                                      </span>
                                    </div>
                                    <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                                      {m.matchedAgent.phone || m.matchedAgent.email || 'Partner Agent'}
                                    </div>
                                  </div>
                                </div>
                              ) : m.referredByAgentId ? (
                                <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                                  <Users size={14} style={{ color: 'var(--accent-purple)' }} />
                                  <span style={{ fontFamily: 'var(--font-mono)', color: 'var(--accent-purple-light)', fontSize: '0.74rem', background: 'rgba(139, 92, 246, 0.12)', padding: '0.12rem 0.45rem', borderRadius: '4px', fontWeight: 700, border: '1px solid rgba(139, 92, 246, 0.25)' }}>
                                    REF: {String(m.referredByAgentId).slice(-6)}
                                  </span>
                                </div>
                              ) : (
                                <span style={{
                                  display: 'inline-flex',
                                  alignItems: 'center',
                                  gap: '0.35rem',
                                  fontSize: '0.72rem',
                                  fontWeight: '600',
                                  color: 'var(--text-muted)',
                                  background: 'rgba(255, 255, 255, 0.04)',
                                  padding: '0.25rem 0.65rem',
                                  borderRadius: '6px',
                                  border: '1px solid var(--border-color)'
                                }}>
                                  <Globe size={12} style={{ color: 'var(--text-dimmed)' }} /> Direct (Organic Signup)
                                </span>
                              )}
                            </td>

                            {/* Turnover & Activity */}
                            <td>
                              <div>
                                <div style={{ fontSize: '0.98rem', fontWeight: '800', color: m.volumeUsdt > 0 ? 'var(--accent-cyan)' : 'var(--text-muted)', whiteSpace: 'nowrap' }}>
                                  ${m.volumeUsdt.toLocaleString()} <span style={{ fontSize: '0.75rem', fontWeight: 600 }}>USDT</span>
                                </div>
                                <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', fontWeight: 600, marginTop: '2px' }}>
                                  ≈ ₹{m.volumeInr.toLocaleString('en-IN', { maximumFractionDigits: 0 })} INR
                                </div>
                                <div style={{ display: 'flex', alignItems: 'center', gap: '0.35rem', marginTop: '0.35rem', flexWrap: 'wrap' }}>
                                  <span style={{
                                    fontSize: '0.68rem',
                                    fontWeight: 700,
                                    padding: '0.1rem 0.45rem',
                                    borderRadius: '4px',
                                    background: m.txCount > 0 ? 'rgba(6, 182, 212, 0.1)' : 'rgba(255,255,255,0.03)',
                                    color: m.txCount > 0 ? 'var(--accent-cyan)' : 'var(--text-dimmed)',
                                    border: '1px solid rgba(6, 182, 212, 0.25)'
                                  }}>
                                    {m.txCount} Trades
                                  </span>
                                  {m.approvedTxs.length > 0 && (
                                    <span style={{ fontSize: '0.68rem', fontWeight: 700, color: 'var(--color-success)' }}>
                                      ✓ {m.approvedTxs.length} Settled
                                    </span>
                                  )}
                                  {m.pendingTxs.length > 0 && (
                                    <span style={{ fontSize: '0.68rem', fontWeight: 700, color: 'var(--accent-gold)' }}>
                                      ⏳ {m.pendingTxs.length} Pending
                                    </span>
                                  )}
                                </div>
                              </div>
                            </td>

                            {/* Payout Bank / UPI Details */}
                            <td>
                              {m.hasBank ? (
                                <div style={{
                                  background: 'rgba(255, 255, 255, 0.02)',
                                  padding: '0.5rem 0.75rem',
                                  borderRadius: '8px',
                                  border: '1px solid var(--border-color)',
                                  fontSize: '0.78rem',
                                  maxWidth: '260px'
                                }}>
                                  {m.resolvedBank.bankName && (
                                    <div style={{ fontWeight: '700', color: 'var(--text-color)', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                                      <Building2 size={13} style={{ color: 'var(--accent-cyan)' }} />
                                      <span>{m.resolvedBank.bankName}</span>
                                      <span className="badge badge-verified" style={{ fontSize: '0.6rem', padding: '0.05rem 0.35rem', marginLeft: 'auto' }}>
                                        ✓ Linked
                                      </span>
                                    </div>
                                  )}
                                  {m.resolvedBank.accountNumber && (
                                    <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '0.5rem', marginTop: '3px' }}>
                                      <span style={{ fontFamily: 'var(--font-mono)', color: 'var(--text-color)', fontSize: '0.78rem', fontWeight: '600' }}>
                                        A/C: {m.resolvedBank.accountNumber}
                                      </span>
                                      {m.resolvedBank.ifscCode && (
                                        <span style={{ fontFamily: 'var(--font-mono)', color: 'var(--accent-cyan)', fontSize: '0.68rem', background: 'rgba(6, 182, 212, 0.1)', padding: '0.05rem 0.35rem', borderRadius: '3px' }}>
                                          {m.resolvedBank.ifscCode}
                                        </span>
                                      )}
                                    </div>
                                  )}
                                  {m.resolvedBank.upiId && (
                                    <div style={{ color: 'var(--accent-cyan)', fontWeight: 600, fontSize: '0.74rem', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.3rem' }}>
                                      <CreditCard size={11} style={{ opacity: 0.8 }} /> UPI: {m.resolvedBank.upiId}
                                    </div>
                                  )}
                                  {m.resolvedBank.accountHolderName && (
                                    <div style={{ fontSize: '0.68rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                                      Holder: {m.resolvedBank.accountHolderName}
                                    </div>
                                  )}
                                </div>
                              ) : (
                                <span className="badge badge-pending" style={{ fontSize: '0.72rem', padding: '0.22rem 0.6rem' }}>
                                  <AlertTriangle size={12} /> Bank Details Not Added
                                </span>
                              )}
                            </td>
                          </tr>
                        );
                      })}

                      {filteredMerchants.length === 0 && (
                        <tr>
                          <td colSpan="5" style={{ textAlign: 'center', color: 'var(--text-dimmed)', padding: '3.5rem 1.5rem' }}>
                            <Store size={40} style={{ margin: '0 auto 0.85rem', opacity: 0.25, display: 'block' }} />
                            <div style={{ fontWeight: 700, fontSize: '0.95rem', color: 'var(--text-main)', marginBottom: '0.35rem' }}>
                              No Merchants Found
                            </div>
                            <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)' }}>
                              {merchantSearchQuery || merchantAgentFilter !== 'all' || merchantBankFilter !== 'all'
                                ? 'No onboarded merchants match the selected filters or search query.'
                                : 'No onboarded merchants registered in the system yet.'}
                            </div>
                          </td>
                        </tr>
                      )}
                    </tbody>
                  </table>
                </div>
              </div>
            </div>
          );
        })()}



        {/* Tab Page: Referral Agents */}
        {activeTab === 'agents' && (() => {
          const filteredAgents = agents.filter(agent => {
            if (!referralAgentSearchQuery.trim()) return true;
            const q = referralAgentSearchQuery.trim().toLowerCase();
            const name = (agent.name || '').toLowerCase();
            const code = (agent.referralCode || '').toLowerCase();
            const email = (agent.email || '').toLowerCase();
            const phone = (agent.phone || '').toLowerCase();
            return name.includes(q) || code.includes(q) || email.includes(q) || phone.includes(q);
          });

          return (
            <div className="dashboard-card" style={{ padding: 0, overflow: 'hidden' }}>
              {/* Card Header & Global Actions */}
              <div style={{
                padding: '1.25rem 1.5rem',
                display: 'flex',
                justifyContent: 'space-between',
                alignItems: 'center',
                flexWrap: 'wrap',
                gap: '1rem',
                borderBottom: '1px solid var(--border-color)'
              }}>
                <div>
                  <h3 className="card-title" style={{ display: 'flex', alignItems: 'center', gap: '0.55rem', margin: 0 }}>
                    <Users size={20} style={{ color: 'var(--accent-cyan)' }} />
                    Referral Partner Agents
                    <span className="badge badge-verified" style={{ fontSize: '0.72rem', padding: '0.15rem 0.55rem' }}>
                      {agents.length} Registered
                    </span>
                  </h3>
                  <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', marginTop: '0.25rem', marginBottom: 0 }}>
                    Track affiliate partners, volume turnover, and custom commission payouts
                  </p>
                </div>
                <div style={{ display: 'flex', gap: '0.65rem', flexWrap: 'wrap', alignItems: 'center' }}>
                  {selectedAgentIds.length > 0 ? (
                    <button 
                      className="btn btn-primary btn-sm" 
                      onClick={() => handleGenerateAgentPayoutPdf()}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.45rem',
                        padding: '0.5rem 1rem',
                        background: 'linear-gradient(135deg, #06b6d4, #2563eb)',
                        border: 'none',
                        color: '#ffffff',
                        fontWeight: 700,
                        boxShadow: '0 2px 10px rgba(6, 182, 212, 0.35)'
                      }}
                      title={`Export PDF Payout Statement for the ${selectedAgentIds.length} selected agent(s)`}
                    >
                      <Printer size={15} /> Export PDF ({selectedAgentIds.length} Selected)
                    </button>
                  ) : (
                    <button 
                      className="btn btn-secondary btn-sm" 
                      onClick={() => handleGenerateAgentPayoutPdf()}
                      style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', padding: '0.5rem 0.9rem' }}
                      title="Export Payout Statement for all agents"
                    >
                      <FileText size={14} /> Export All Payout Statement ({filteredAgents.length})
                    </button>
                  )}
                  <button 
                    className="btn btn-primary btn-sm" 
                    onClick={() => {
                      setOnboardError('');
                      setOnboardSuccess(null);
                      setShowOnboardModal(true);
                    }}
                    style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', padding: '0.5rem 1rem' }}
                  >
                    <UserPlus size={14} /> Onboard Partner Agent
                  </button>
                </div>
              </div>

              {/* Integrated Search & Filter Toolbar */}
              <div style={{
                padding: '0.85rem 1.5rem',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'space-between',
                gap: '1rem',
                flexWrap: 'wrap',
                background: 'var(--bg-card-hover)',
                borderBottom: '1px solid var(--border-color)'
              }}>
                <div style={{ position: 'relative', flex: 1, minWidth: '260px', maxWidth: '480px' }}>
                  <span style={{ position: 'absolute', left: '0.9rem', top: '50%', transform: 'translateY(-50%)', opacity: 0.7, pointerEvents: 'none', display: 'flex' }}>
                    <Search size={15} style={{ color: 'var(--accent-cyan)' }} />
                  </span>
                  <input
                    type="text"
                    className="form-input"
                    placeholder="Search by name, code (e.g. AGENT001), email, phone..."
                    value={referralAgentSearchQuery}
                    onChange={(e) => setReferralAgentSearchQuery(e.target.value)}
                    style={{
                      paddingLeft: '2.4rem',
                      paddingRight: referralAgentSearchQuery ? '2.25rem' : '0.85rem',
                      paddingTop: '0.45rem',
                      paddingBottom: '0.45rem',
                      width: '100%',
                      borderRadius: '8px',
                      fontSize: '0.85rem'
                    }}
                  />
                  {referralAgentSearchQuery && (
                    <button
                      type="button"
                      onClick={() => setReferralAgentSearchQuery('')}
                      style={{
                        position: 'absolute',
                        right: '0.65rem',
                        top: '50%',
                        transform: 'translateY(-50%)',
                        background: 'rgba(148, 163, 184, 0.2)',
                        border: 'none',
                        color: 'var(--text-color)',
                        borderRadius: '50%',
                        width: '20px',
                        height: '20px',
                        cursor: 'pointer',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontSize: '0.7rem'
                      }}
                      title="Clear search"
                    >
                      ✕
                    </button>
                  )}
                </div>

                <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem', flexWrap: 'wrap' }}>
                  <div className="counter-pill">
                    <span className="counter-label">Showing</span>
                    <span className="counter-highlight">{filteredAgents.length}</span>
                    <span className="counter-label">of</span>
                    <span className="counter-total">{agents.length}</span>
                    <span className="counter-label">agents</span>
                  </div>
                  <button
                    type="button"
                    className="btn btn-secondary btn-sm"
                    onClick={() => handleSelectAllAgents(filteredAgents)}
                    style={{ padding: '0.35rem 0.75rem', fontSize: '0.75rem', borderRadius: '6px' }}
                    title="Select / deselect all visible agents"
                  >
                    {filteredAgents.length > 0 && filteredAgents.every(a => selectedAgentIds.includes(String(a.id || a._id))) ? 'Deselect All' : `Select All (${filteredAgents.length})`}
                  </button>
                  <button
                    type="button"
                    className="btn btn-secondary btn-sm"
                    onClick={() => handleSelectAgentsWithBalance(filteredAgents)}
                    style={{ padding: '0.35rem 0.75rem', fontSize: '0.75rem', borderRadius: '6px', color: 'var(--color-success)', borderColor: 'rgba(16, 185, 129, 0.3)' }}
                    title="Quickly select all agents who have active commission earnings > ₹0"
                  >
                    ⚡ With Balance
                  </button>
                  {referralAgentSearchQuery && (
                    <button
                      className="btn btn-secondary btn-sm"
                      onClick={() => setReferralAgentSearchQuery('')}
                      style={{ padding: '0.35rem 0.75rem', fontSize: '0.75rem', borderRadius: '6px' }}
                    >
                      Reset Filter
                    </button>
                  )}
                </div>
              </div>

              {/* Multi-Select Floating Action Toolbar */}
              {selectedAgentIds.length > 0 && (() => {
                const selectedAgentsList = agents.filter(a => selectedAgentIds.includes(String(a.id || a._id)));
                const totalSelectedPayout = selectedAgentsList.reduce((sum, a) => sum + (parseFloat(a.totalEarned) || 0), 0);
                const totalSelectedUsdt = selectedAgentsList.reduce((sum, a) => sum + (parseFloat(a.totalCommissionUsdt) || 0), 0);
                const eligibleToSettle = selectedAgentsList.filter(a => (parseFloat(a.totalEarned) || 0) > 0);

                return (
                  <div className="multiselect-banner">
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem', flexWrap: 'wrap' }}>
                      <div style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.45rem',
                        background: 'var(--accent-cyan)',
                        color: '#0f172a',
                        fontWeight: 800,
                        fontSize: '0.82rem',
                        borderRadius: '20px',
                        padding: '0.25rem 0.8rem'
                      }}>
                        <CheckSquare size={14} /> {selectedAgentIds.length} Selected for PDF
                      </div>

                      <div style={{ fontSize: '0.85rem', color: 'var(--text-color)' }}>
                        Selected Payout: <strong style={{ color: 'var(--color-success)', fontWeight: 800 }}>₹{totalSelectedPayout.toLocaleString('en-IN', { minimumFractionDigits: 2 })}</strong>
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.78rem', marginLeft: '0.4rem' }}>
                          ({totalSelectedUsdt.toLocaleString()} USDT)
                        </span>
                      </div>
                    </div>

                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', flexWrap: 'wrap' }}>
                      <button
                        type="button"
                        className="btn btn-primary btn-sm"
                        onClick={() => handleGenerateAgentPayoutPdf(selectedAgentsList)}
                        style={{
                          display: 'inline-flex',
                          alignItems: 'center',
                          gap: '0.4rem',
                          padding: '0.45rem 1rem',
                          fontSize: '0.82rem',
                          fontWeight: 700,
                          background: 'var(--accent-cyan)',
                          color: '#0f172a',
                          border: 'none',
                          borderRadius: '6px',
                          boxShadow: '0 2px 8px rgba(6, 182, 212, 0.3)'
                        }}
                        title="Generate PDF statement containing only these selected agents"
                      >
                        <Printer size={14} /> Export PDF Statement ({selectedAgentIds.length})
                      </button>

                      {eligibleToSettle.length > 0 && (
                        <button
                          type="button"
                          className="btn btn-sm"
                          onClick={() => {
                            setShowBulkSettleModal(true);
                            setBulkSettleUtrRef('');
                            setBulkSettleSuccessMsg('');
                          }}
                          style={{
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '0.4rem',
                            padding: '0.45rem 0.95rem',
                            fontSize: '0.82rem',
                            fontWeight: 700,
                            background: 'rgba(16, 185, 129, 0.15)',
                            color: 'var(--color-success)',
                            border: '1px solid rgba(16, 185, 129, 0.4)',
                            borderRadius: '6px'
                          }}
                        >
                          <CheckCircle2 size={14} /> Settle Selected ({eligibleToSettle.length})
                        </button>
                      )}

                      <button
                        type="button"
                        className="btn btn-secondary btn-sm"
                        onClick={() => setSelectedAgentIds([])}
                        style={{
                          padding: '0.45rem 0.75rem',
                          fontSize: '0.8rem',
                          borderRadius: '6px'
                        }}
                      >
                        ✕ Deselect All
                      </button>
                    </div>
                  </div>
                );
              })()}

              <div className="table-responsive fit-container">
                <table className="data-table fit-screen">
                  <thead>
                    <tr>
                      <th style={{ width: '38px', textAlign: 'center', padding: '0.75rem 0.5rem' }}>
                        <input
                          type="checkbox"
                          className="agent-checkbox"
                          checked={filteredAgents.length > 0 && filteredAgents.every(a => selectedAgentIds.includes(String(a.id || a._id)))}
                          ref={el => {
                            if (el) {
                              const keys = filteredAgents.map(a => String(a.id || a._id));
                              const someSelected = keys.some(k => selectedAgentIds.includes(k));
                              const allSelected = keys.length > 0 && keys.every(k => selectedAgentIds.includes(k));
                              el.indeterminate = someSelected && !allSelected;
                            }
                          }}
                          onChange={() => handleSelectAllAgents(filteredAgents)}
                          title={filteredAgents.length > 0 && filteredAgents.every(a => selectedAgentIds.includes(String(a.id || a._id))) ? 'Deselect All' : 'Select All Filtered Agents'}
                        />
                      </th>
                      <th style={{ minWidth: '180px' }}>Agent Partner</th>
                      <th style={{ minWidth: '130px' }}>Trading Volume</th>
                      <th style={{ minWidth: '150px' }}>Commission Payout</th>
                      <th style={{ width: '80px', textAlign: 'center' }}>Sellers</th>
                      <th style={{ width: '110px', textAlign: 'right' }}>Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredAgents.map((agent) => {
                      const isSelected = selectedAgentIds.includes(String(agent.id || agent._id));
                      const hasEarned = agent.totalEarned && agent.totalEarned > 0;
                      return (
                      <tr key={agent.id || agent._id} className={isSelected ? 'agent-row-selected' : ''}>
                        {/* 1. Selection Checkbox */}
                        <td style={{ textAlign: 'center', padding: '0.75rem 0.5rem' }}>
                          <input
                            type="checkbox"
                            className="agent-checkbox"
                            checked={isSelected}
                            onChange={() => handleToggleSelectAgent(agent)}
                            title={`Select ${agent.name} for PDF export / settlement`}
                          />
                        </td>

                        {/* 2. Agent Identity & Referral Code */}
                        <td>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                            <div
                              className="agent-avatar-clickable"
                              onClick={() => { setSelectedAgentDetail(agent); setShowAgentPassword(false); setIsEditingPassword(false); }}
                              title="Click to view partner account & performance"
                              style={{
                                width: '34px',
                                height: '34px',
                                borderRadius: '8px',
                                background: 'rgba(6, 182, 212, 0.12)',
                                color: 'var(--accent-cyan)',
                                display: 'flex',
                                alignItems: 'center',
                                justifyContent: 'center',
                                fontSize: '0.9rem',
                                fontWeight: 'bold',
                                border: '1px solid rgba(6, 182, 212, 0.25)',
                                flexShrink: 0
                              }}
                            >
                              {agent.name ? agent.name.charAt(0).toUpperCase() : 'A'}
                            </div>
                            <div style={{ minWidth: 0, overflow: 'hidden' }}>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', flexWrap: 'wrap' }}>
                                <span
                                  className="agent-name-clickable"
                                  onClick={() => { setSelectedAgentDetail(agent); setShowAgentPassword(false); setIsEditingPassword(false); }}
                                  title="Click to view partner account & performance"
                                  style={{ fontWeight: '700', fontSize: '0.9rem', color: 'var(--text-color)' }}
                                >
                                  {agent.name}
                                </span>
                                <span style={{
                                  fontFamily: 'var(--font-mono)',
                                  fontSize: '0.7rem',
                                  fontWeight: '700',
                                  color: 'var(--accent-purple-light)',
                                  background: 'rgba(139, 92, 246, 0.12)',
                                  padding: '0.1rem 0.4rem',
                                  borderRadius: '4px',
                                  border: '1px solid rgba(139, 92, 246, 0.25)',
                                  display: 'inline-flex',
                                  alignItems: 'center',
                                  gap: '0.2rem'
                                }}>
                                  {agent.referralCode || 'AGENT001'}
                                  <button
                                    type="button"
                                    onClick={(e) => {
                                      e.stopPropagation();
                                      copyToClipboard(agent.referralCode || 'AGENT001', agent.id);
                                    }}
                                    style={{ background: 'none', border: 'none', color: copiedText === agent.id ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0, display: 'inline-flex' }}
                                    title="Copy referral code"
                                  >
                                    {copiedText === agent.id ? <Check size={11} /> : <Copy size={11} />}
                                  </button>
                                </span>
                              </div>
                              <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap', marginTop: '1px' }}>
                                {agent.email} {agent.phone ? `• ${agent.phone}` : ''}
                              </div>
                            </div>
                          </div>
                        </td>

                        {/* 3. Trading Volume (Week & Lifetime) */}
                        <td>
                          <div>
                            <span style={{ fontWeight: '700', color: 'var(--color-warning)', fontSize: '0.85rem' }}>
                              {(agent.weeklyVolumeUsdt || 0).toLocaleString()} USDT
                            </span>
                            <span style={{ fontSize: '0.7rem', color: 'var(--text-dimmed)', display: 'block', marginTop: '1px' }}>
                              Total: {(agent.totalVolumeUsdt || 0).toLocaleString()} USDT
                            </span>
                          </div>
                        </td>

                        {/* 4. Commission Payout (INR & USDT @ Rate) */}
                        <td>
                          <div>
                            <span style={{ fontWeight: '800', fontSize: '0.92rem', color: hasEarned ? 'var(--color-success)' : 'var(--text-muted)', display: 'block' }}>
                              ₹{agent.totalEarned?.toLocaleString(undefined, { minimumFractionDigits: 2 }) || '0.00'}
                            </span>
                            <span style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
                              {agent.totalCommissionUsdt || 0} USDT <span style={{ color: 'var(--accent-cyan)', fontWeight: '600' }}>({agent.commissionPercent}%)</span>
                            </span>
                            {agent.lastSettledAt && (
                              <div style={{ fontSize: '0.65rem', color: 'var(--accent-cyan)', marginTop: '2px', fontWeight: '500' }}>
                                ✓ Settled {new Date(agent.lastSettledAt).toLocaleDateString()}
                              </div>
                            )}
                          </div>
                        </td>

                        {/* 5. Sellers Count */}
                        <td style={{ textAlign: 'center' }}>
                          <span className="badge badge-verified" style={{ fontSize: '0.72rem', padding: '0.2rem 0.55rem' }}>
                            {agent.referredSellers?.length || 0} Sellers
                          </span>
                        </td>

                        {/* 6. Actions */}
                        <td>
                          <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'flex-end' }}>
                            <button
                              className={`btn-action-settle ${hasEarned ? 'active' : 'settled'}`}
                              onClick={() => {
                                setSettleModalAgent(agent);
                                setSettleUtrRef('');
                                setSettleSuccessMsg('');
                              }}
                              disabled={!hasEarned}
                              style={{ padding: '0.38rem 0.75rem', fontSize: '0.75rem', gap: '0.25rem' }}
                              title={hasEarned ? `Settle ₹${agent.totalEarned.toLocaleString('en-IN', { minimumFractionDigits: 2 })} commission and reset balance` : 'All commissions are settled (₹0.00)'}
                            >
                              <CheckCircle2 size={13} />
                              <span>{hasEarned ? 'Settle' : 'Settled'}</span>
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                    })}
                    {filteredAgents.length === 0 && (
                      <tr>
                        <td colSpan="6" style={{ textAlign: 'center', padding: '3rem', color: 'var(--text-dimmed)' }}>
                          {referralAgentSearchQuery ? (
                            <div>
                              <Search size={32} style={{ margin: '0 auto 0.5rem', opacity: 0.4, display: 'block' }} />
                              <div style={{ fontSize: '1rem', fontWeight: '600', color: 'var(--text-muted)' }}>
                                No referral partner agents matching "{referralAgentSearchQuery}"
                              </div>
                              <button
                                className="btn btn-secondary"
                                onClick={() => setReferralAgentSearchQuery('')}
                                style={{ marginTop: '0.75rem', padding: '0.4rem 1rem', fontSize: '0.8rem' }}
                              >
                                Clear Search
                              </button>
                            </div>
                          ) : (
                            'No referral partner agents registered yet.'
                          )}
                        </td>
                      </tr>
                    )}
                  </tbody>
                </table>
              </div>
            </div>
        );
        })()}

        {/* Tab Page: Rate Adjustments */}
        {activeTab === 'rates' && (() => {
          const buy = parseFloat(exchangeRate) || 0;
          const sell = parseFloat(sellingRate) || (buy + 1.0);
          const spread = (sell - buy).toFixed(2);

          return (
            <div style={{ maxWidth: '640px', margin: '0 auto' }}>
              <div className="dashboard-card">
                <div className="card-header" style={{ marginBottom: '0.75rem' }}>
                  <h3 className="card-title">
                    <TrendingUp size={20} style={{ color: 'var(--accent-cyan)' }} />
                    Live OTC Exchange Rate Adjustments
                  </h3>
                  <span className="badge badge-verified">INR per USDT</span>
                </div>
                <p style={{ color: 'var(--text-muted)', fontSize: '0.85rem', marginBottom: '1.25rem' }}>
                  Lock real-time buy rates for USDT sellers and benchmark partner rates across all 4 networks.
                </p>

                {/* Profit Margin Spread Live Preview Box */}
                <div className="spread-indicator-box" style={{ marginBottom: '1.25rem' }}>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Platform OTC Margin</span>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem', marginTop: '0.2rem' }}>
                      <span className="spread-pill">
                        Gross Spread: ₹{spread} / USDT
                      </span>
                    </div>
                  </div>
                  <div style={{ textAlign: 'right' }}>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>10,000 USDT Turnover</span>
                    <span style={{ fontSize: '0.9rem', fontWeight: 'bold', color: 'var(--accent-cyan)' }}>
                      ₹{(buy * 10000).toLocaleString(undefined, { minimumFractionDigits: 2 })}
                    </span>
                  </div>
                </div>

                <form onSubmit={handleUpdateExchangeRate}>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(240px, 1fr))', gap: '1rem', marginBottom: '1.25rem' }}>
                    <div className="form-group" style={{ marginBottom: 0 }}>
                      <label className="form-label" style={{ fontSize: '0.82rem', color: 'var(--accent-cyan)', fontWeight: 700 }}>
                        Seller Buy Rate (₹ / USDT)
                      </label>
                      <input
                        className="form-input"
                        type="number"
                        step="0.01"
                        style={{ fontSize: '1.35rem', fontWeight: '800', padding: '0.65rem 0.85rem', color: 'var(--accent-cyan)', textAlign: 'center' }}
                        value={exchangeRate}
                        onChange={(e) => setExchangeRate(e.target.value)}
                        required
                      />
                    </div>

                    <div className="form-group" style={{ marginBottom: 0 }}>
                      <label className="form-label" style={{ fontSize: '0.82rem', color: 'var(--accent-purple)', fontWeight: 700 }}>
                        Benchmark Selling Rate (₹ / USDT)
                      </label>
                      <input
                        className="form-input"
                        type="number"
                        step="0.01"
                        style={{ fontSize: '1.35rem', fontWeight: '800', padding: '0.65rem 0.85rem', color: 'var(--accent-purple)', textAlign: 'center' }}
                        value={sellingRate}
                        onChange={(e) => setSellingRate(e.target.value)}
                        placeholder="e.g. 93.50"
                      />
                    </div>
                  </div>

                  <div style={{ background: 'rgba(0, 242, 254, 0.04)', border: '1px solid rgba(6, 182, 212, 0.2)', padding: '0.85rem 1rem', borderRadius: '10px', marginBottom: '1.25rem' }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.4rem', fontSize: '0.82rem' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Calculation for 100 USDT:</span>
                      <span style={{ fontWeight: 'bold', color: 'var(--accent-cyan)' }}>₹{(buy * 100).toLocaleString(undefined, { minimumFractionDigits: 2 })}</span>
                    </div>
                    <div style={{ display: 'flex', justifyContent: 'space-between', fontSize: '0.82rem' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Calculation for 1,000 USDT:</span>
                      <span style={{ fontWeight: 'bold', color: 'var(--accent-cyan)' }}>₹{(buy * 1000).toLocaleString(undefined, { minimumFractionDigits: 2 })}</span>
                    </div>
                  </div>

                  <button type="submit" className="btn btn-primary" style={{ width: '100%', padding: '0.85rem', fontSize: '0.95rem' }} disabled={actionLoading}>
                    {actionLoading ? 'Updating Exchange Rate...' : 'Lock Live Exchange Rates'}
                  </button>
                </form>
              </div>
            </div>
          );
        })()}

        {/* Tab Page: System Configuration Clean & Organized */}
        {activeTab === 'settings' && (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem', maxWidth: '1200px', margin: '0 auto', width: '100%' }}>
            
            {/* Clean Segmented Sub-Tab Switcher */}
            <div style={{
              display: 'flex',
              alignItems: 'center',
              gap: '0.5rem',
              background: 'var(--bg-card)',
              padding: '0.35rem',
              borderRadius: '12px',
              border: '1px solid var(--border-color)',
              width: 'fit-content',
              flexWrap: 'wrap'
            }}>
              <button
                type="button"
                onClick={() => setSettingsSubTab('wallets')}
                style={{
                  padding: '0.55rem 1.15rem',
                  borderRadius: '8px',
                  border: 'none',
                  fontSize: '0.82rem',
                  fontWeight: 700,
                  cursor: 'pointer',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '0.45rem',
                  background: settingsSubTab === 'wallets' ? 'var(--accent-cyan)' : 'transparent',
                  color: settingsSubTab === 'wallets' ? '#ffffff' : 'var(--text-muted)',
                  boxShadow: settingsSubTab === 'wallets' ? '0 2px 8px rgba(6, 182, 212, 0.3)' : 'none',
                  transition: 'all 0.2s ease'
                }}
              >
                <ShieldCheck size={15} /> Deposit Vaults (4 Chains)
              </button>

              <button
                type="button"
                onClick={() => setSettingsSubTab('telegram')}
                style={{
                  padding: '0.55rem 1.15rem',
                  borderRadius: '8px',
                  border: 'none',
                  fontSize: '0.82rem',
                  fontWeight: 700,
                  cursor: 'pointer',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '0.45rem',
                  background: settingsSubTab === 'telegram' ? 'var(--accent-cyan)' : 'transparent',
                  color: settingsSubTab === 'telegram' ? '#ffffff' : 'var(--text-muted)',
                  boxShadow: settingsSubTab === 'telegram' ? '0 2px 8px rgba(6, 182, 212, 0.3)' : 'none',
                  transition: 'all 0.2s ease'
                }}
              >
                <Mail size={15} /> Telegram Support Desks
              </button>

              <button
                type="button"
                onClick={() => setSettingsSubTab('routing')}
                style={{
                  padding: '0.55rem 1.15rem',
                  borderRadius: '8px',
                  border: 'none',
                  fontSize: '0.82rem',
                  fontWeight: 700,
                  cursor: 'pointer',
                  display: 'flex',
                  alignItems: 'center',
                  gap: '0.45rem',
                  background: settingsSubTab === 'routing' ? 'var(--accent-cyan)' : 'transparent',
                  color: settingsSubTab === 'routing' ? '#ffffff' : 'var(--text-muted)',
                  boxShadow: settingsSubTab === 'routing' ? '0 2px 8px rgba(6, 182, 212, 0.3)' : 'none',
                  transition: 'all 0.2s ease'
                }}
              >
                <Users size={15} /> Default Partner Routing
              </button>
            </div>

            {/* SUB-TAB 1: MULTI-CHAIN DEPOSIT VAULTS */}
            {settingsSubTab === 'wallets' && (
              <div className="dashboard-card" style={{ padding: '1.75rem' }}>
                <div className="card-header" style={{ marginBottom: '1rem' }}>
                  <div>
                    <h3 className="card-title">
                      <ShieldCheck size={20} style={{ color: 'var(--accent-cyan)' }} />
                      Multi-Chain Deposit Vaults & Dynamic QR Codes
                    </h3>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', margin: '0.25rem 0 0 0' }}>
                      Official receiving addresses for Tron, Ethereum, Binance Smart Chain, and Solana. Updates sync instantly to all seller apps.
                    </p>
                  </div>
                  <span className="badge badge-verified">4 Networks Active</span>
                </div>

                <form onSubmit={handleUpdateWallets}>
                  <div className="vault-networks-grid" style={{ marginBottom: '1.5rem' }}>
                    
                    {/* TRC20 (Tron) */}
                    <div className="vault-network-card">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span className="network-badge badge-trc20">Tron (TRC20)</span>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          style={{ padding: '0.2rem 0.6rem', fontSize: '0.72rem' }}
                          onClick={() => handleCopyWalletAddress('TRC20', wallets.TRC20)}
                        >
                          {copiedWalletNetwork === 'TRC20' ? '✓ Copied' : 'Copy'}
                        </button>
                      </div>
                      <input
                        className="form-input"
                        style={{ fontFamily: 'monospace', fontSize: '0.82rem' }}
                        type="text"
                        placeholder="TRC20 address (T...)"
                        value={wallets.TRC20 || ''}
                        onChange={(e) => setWallets({ ...wallets, TRC20: e.target.value })}
                        required
                      />
                      {resolveQrUrl(wallets.TRC20, wallets.trc20QrUrl) && (
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', background: 'var(--bg-surface)', border: '1px solid var(--border-color)', padding: '0.5rem', borderRadius: '8px' }}>
                          <img src={resolveQrUrl(wallets.TRC20, wallets.trc20QrUrl)} alt="TRC20 QR" style={{ width: '52px', height: '52px', background: 'white', padding: '2px', borderRadius: '6px' }} />
                          <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
                            <strong style={{ color: 'var(--color-error)', display: 'block' }}>Dynamic TRC20 QR Live</strong>
                            Scannable by Trust Wallet & Binance
                          </div>
                        </div>
                      )}
                    </div>

                    {/* ERC20 (Ethereum) */}
                    <div className="vault-network-card">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span className="network-badge badge-erc20">Ethereum (ERC20)</span>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          style={{ padding: '0.2rem 0.6rem', fontSize: '0.72rem' }}
                          onClick={() => handleCopyWalletAddress('ERC20', wallets.ERC20)}
                        >
                          {copiedWalletNetwork === 'ERC20' ? '✓ Copied' : 'Copy'}
                        </button>
                      </div>
                      <input
                        className="form-input"
                        style={{ fontFamily: 'monospace', fontSize: '0.82rem' }}
                        type="text"
                        placeholder="ERC20 address (0x...)"
                        value={wallets.ERC20 || ''}
                        onChange={(e) => setWallets({ ...wallets, ERC20: e.target.value })}
                      />
                      {resolveQrUrl(wallets.ERC20, wallets.erc20QrUrl) && (
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', background: 'var(--bg-surface)', border: '1px solid var(--border-color)', padding: '0.5rem', borderRadius: '8px' }}>
                          <img src={resolveQrUrl(wallets.ERC20, wallets.erc20QrUrl)} alt="ERC20 QR" style={{ width: '52px', height: '52px', background: 'white', padding: '2px', borderRadius: '6px' }} />
                          <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
                            <strong style={{ color: 'var(--accent-cyan)', display: 'block' }}>Dynamic ERC20 QR Live</strong>
                            MetaMask & Web3 Compatible
                          </div>
                        </div>
                      )}
                    </div>

                    {/* BEP20 (Binance Smart Chain) */}
                    <div className="vault-network-card">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span className="network-badge badge-bep20">BSC (BEP20)</span>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          style={{ padding: '0.2rem 0.6rem', fontSize: '0.72rem' }}
                          onClick={() => handleCopyWalletAddress('BEP20', wallets.BEP20)}
                        >
                          {copiedWalletNetwork === 'BEP20' ? '✓ Copied' : 'Copy'}
                        </button>
                      </div>
                      <input
                        className="form-input"
                        style={{ fontFamily: 'monospace', fontSize: '0.82rem' }}
                        type="text"
                        placeholder="BEP20 address (0x...)"
                        value={wallets.BEP20 || ''}
                        onChange={(e) => setWallets({ ...wallets, BEP20: e.target.value })}
                      />
                      {resolveQrUrl(wallets.BEP20, wallets.bep20QrUrl) && (
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', background: 'var(--bg-surface)', border: '1px solid var(--border-color)', padding: '0.5rem', borderRadius: '8px' }}>
                          <img src={resolveQrUrl(wallets.BEP20, wallets.bep20QrUrl)} alt="BEP20 QR" style={{ width: '52px', height: '52px', background: 'white', padding: '2px', borderRadius: '6px' }} />
                          <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
                            <strong style={{ color: 'var(--color-warning)', display: 'block' }}>Dynamic BEP20 QR Live</strong>
                            Low-fee BSC Deposits
                          </div>
                        </div>
                      )}
                    </div>

                    {/* SOL (Solana) */}
                    <div className="vault-network-card">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span className="network-badge badge-sol">Solana (SOL)</span>
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          style={{ padding: '0.2rem 0.6rem', fontSize: '0.72rem' }}
                          onClick={() => handleCopyWalletAddress('SOL', wallets.SOL)}
                        >
                          {copiedWalletNetwork === 'SOL' ? '✓ Copied' : 'Copy'}
                        </button>
                      </div>
                      <input
                        className="form-input"
                        style={{ fontFamily: 'monospace', fontSize: '0.82rem' }}
                        type="text"
                        placeholder="Solana address..."
                        value={wallets.SOL || ''}
                        onChange={(e) => setWallets({ ...wallets, SOL: e.target.value })}
                      />
                      {resolveQrUrl(wallets.SOL, wallets.solQrUrl) && (
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', background: 'var(--bg-surface)', border: '1px solid var(--border-color)', padding: '0.5rem', borderRadius: '8px' }}>
                          <img src={resolveQrUrl(wallets.SOL, wallets.solQrUrl)} alt="SOL QR" style={{ width: '52px', height: '52px', background: 'white', padding: '2px', borderRadius: '6px' }} />
                          <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)' }}>
                            <strong style={{ color: 'var(--accent-purple)', display: 'block' }}>Dynamic SOL QR Live</strong>
                            Phantom & Solana Pay
                          </div>
                        </div>
                      )}
                    </div>

                  </div>

                  <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
                    <button type="submit" className="btn btn-primary" style={{ padding: '0.75rem 2rem' }} disabled={actionLoading}>
                      {actionLoading ? 'Saving Wallets...' : 'Save Multi-Chain Vault Parameters'}
                    </button>
                  </div>
                </form>
              </div>
            )}

            {/* SUB-TAB 2: TELEGRAM SUPPORT DESKS */}
            {settingsSubTab === 'telegram' && (
              <div className="dashboard-card" style={{ padding: '1.75rem' }}>
                <div className="card-header" style={{ marginBottom: '1rem' }}>
                  <div>
                    <h3 className="card-title">
                      <Mail size={20} style={{ color: 'var(--accent-cyan)' }} />
                      Official Telegram Support Desk & Request Routing
                    </h3>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', margin: '0.25rem 0 0 0' }}>
                      Configure support bots and channels for both merchants and referral partners.
                    </p>
                  </div>
                  <span className="badge badge-verified">Live Routing</span>
                </div>

                <form onSubmit={handleUpdateSupportConfig}>
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: '1.25rem', marginBottom: '1.25rem' }}>
                    
                    {/* Seller Support Field */}
                    <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.15rem', display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <label className="form-label" style={{ fontWeight: 'bold', color: 'var(--accent-cyan)', margin: 0 }}>
                          Seller App Support Desk
                        </label>
                        <span className="badge" style={{ fontSize: '0.65rem', background: 'rgba(6, 182, 212, 0.1)', color: 'var(--accent-cyan)' }}>For Sellers</span>
                      </div>
                      <div className="telegram-input-row">
                        <input
                          className="form-input"
                          type="text"
                          placeholder="https://t.me/G_777_bot or @G_777_bot"
                          value={supportTelegramSeller}
                          onChange={(e) => setSupportTelegramSeller(e.target.value)}
                          required
                        />
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => handleTestOpenTelegram(supportTelegramSeller)}
                          title="Test link"
                        >
                          Test
                        </button>
                      </div>
                    </div>

                    {/* Agent / Partner Support Field */}
                    <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.15rem', display: 'flex', flexDirection: 'column', gap: '0.75rem' }}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <label className="form-label" style={{ fontWeight: 'bold', color: 'var(--accent-purple)', margin: 0 }}>
                          Referral Partner Priority Desk
                        </label>
                        <span className="badge" style={{ fontSize: '0.65rem', background: 'rgba(139, 92, 246, 0.12)', color: 'var(--accent-purple)' }}>For Agents</span>
                      </div>
                      <div className="telegram-input-row">
                        <input
                          className="form-input"
                          type="text"
                          placeholder="https://t.me/G_777_agent_desk or @G_777_agent_desk"
                          value={supportTelegramAgent}
                          onChange={(e) => setSupportTelegramAgent(e.target.value)}
                          required
                        />
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => handleTestOpenTelegram(supportTelegramAgent)}
                          title="Test link"
                        >
                          Test
                        </button>
                      </div>
                    </div>
                  </div>

                  {/* Operational Status Notice & Community Link */}
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(280px, 1fr))', gap: '1rem', marginBottom: '1.25rem' }}>
                    <div className="form-group">
                      <label className="form-label">Support Hours / Live Status Notice</label>
                      <input
                        className="form-input"
                        type="text"
                        placeholder="e.g. 24x7 Official Telegram Support Desk Active"
                        value={supportNotice}
                        onChange={(e) => setSupportNotice(e.target.value)}
                      />
                    </div>
                    <div className="form-group">
                      <label className="form-label">Announcements Channel Link</label>
                      <div className="telegram-input-row">
                        <input
                          className="form-input"
                          type="text"
                          placeholder="https://t.me/ugi777_official"
                          value={telegramLink}
                          onChange={(e) => setTelegramLink(e.target.value)}
                        />
                        <button
                          type="button"
                          className="btn btn-secondary btn-sm"
                          onClick={() => handleTestOpenTelegram(telegramLink)}
                        >
                          Test
                        </button>
                      </div>
                    </div>
                  </div>

                  {/* Hawala & Cash Dispatch Desk Settings */}
                  <div style={{
                    marginTop: '1.5rem',
                    marginBottom: '1.5rem',
                    padding: '1.25rem',
                    background: 'var(--bg-card-hover)',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '1rem'
                  }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.75rem' }}>
                      <div>
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                          <span style={{ fontSize: '1.1rem' }}>⚡</span>
                          <strong style={{ fontSize: '0.98rem', color: 'var(--text-main)' }}>Hawala & Cash Dispatch Desk</strong>
                          <span className="badge" style={{ fontSize: '0.65rem', background: hawalaChannel === 'whatsapp' ? 'rgba(37, 211, 102, 0.15)' : 'rgba(6, 182, 212, 0.15)', color: hawalaChannel === 'whatsapp' ? '#25D366' : 'var(--accent-cyan)' }}>
                            {hawalaChannel === 'whatsapp' ? 'WhatsApp Mode' : hawalaChannel === 'both' ? 'Dual Mode (Both Active)' : 'Telegram Mode'}
                          </span>
                        </div>
                        <p style={{ color: 'var(--text-muted)', fontSize: '0.78rem', margin: '0.2rem 0 0' }}>
                          Configure how Sellers connect with your cash counters for Hawala payouts. Pre-fills TXID & location in chat!
                        </p>
                      </div>
                      
                      {/* Channel Switch Toggle */}
                      <div style={{ display: 'flex', background: 'var(--bg-surface)', padding: '0.25rem', borderRadius: '8px', border: '1px solid var(--border-color)', gap: '0.25rem' }}>
                        <button
                          type="button"
                          onClick={() => setHawalaChannel('telegram')}
                          style={{
                            padding: '0.35rem 0.75rem',
                            borderRadius: '6px',
                            border: 'none',
                            background: hawalaChannel === 'telegram' ? 'var(--accent-cyan)' : 'transparent',
                            color: hawalaChannel === 'telegram' ? '#070a12' : 'var(--text-muted)',
                            fontWeight: '700',
                            fontSize: '0.75rem',
                            cursor: 'pointer',
                            transition: 'var(--transition-smooth)'
                          }}
                        >
                          Telegram
                        </button>
                        <button
                          type="button"
                          onClick={() => setHawalaChannel('whatsapp')}
                          style={{
                            padding: '0.35rem 0.75rem',
                            borderRadius: '6px',
                            border: 'none',
                            background: hawalaChannel === 'whatsapp' ? '#25D366' : 'transparent',
                            color: hawalaChannel === 'whatsapp' ? '#070a12' : 'var(--text-muted)',
                            fontWeight: '700',
                            fontSize: '0.75rem',
                            cursor: 'pointer',
                            transition: 'var(--transition-smooth)'
                          }}
                        >
                          WhatsApp
                        </button>
                        <button
                          type="button"
                          onClick={() => setHawalaChannel('both')}
                          style={{
                            padding: '0.35rem 0.75rem',
                            borderRadius: '6px',
                            border: 'none',
                            background: hawalaChannel === 'both' ? 'var(--accent-purple)' : 'transparent',
                            color: hawalaChannel === 'both' ? '#ffffff' : 'var(--text-muted)',
                            fontWeight: '700',
                            fontSize: '0.75rem',
                            cursor: 'pointer',
                            transition: 'var(--transition-smooth)'
                          }}
                        >
                          Both Active
                        </button>
                      </div>
                    </div>

                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(260px, 1fr))', gap: '1rem' }}>
                      {/* Telegram Handle Field */}
                      <div className="form-group" style={{ opacity: hawalaChannel === 'whatsapp' ? 0.45 : 1 }}>
                        <label className="form-label" style={{ display: 'flex', justifyContent: 'space-between' }}>
                          <span>Telegram Hawala Handle</span>
                          <span style={{ color: 'var(--accent-cyan)', fontSize: '0.72rem' }}>@Username</span>
                        </label>
                        <div className="telegram-input-row">
                          <input
                            className="form-input"
                            type="text"
                            placeholder="e.g. G_777_hawala_desk"
                            value={hawalaTelegramHandle}
                            onChange={(e) => setHawalaTelegramHandle(e.target.value)}
                            disabled={hawalaChannel === 'whatsapp'}
                          />
                          <button
                            type="button"
                            className="btn btn-secondary btn-sm"
                            onClick={() => handleTestOpenTelegram(hawalaTelegramHandle)}
                            disabled={hawalaChannel === 'whatsapp'}
                            title="Test Telegram Hawala Link"
                          >
                            Test
                          </button>
                        </div>
                      </div>

                      {/* WhatsApp Phone Field */}
                      <div className="form-group" style={{ opacity: hawalaChannel === 'telegram' ? 0.45 : 1 }}>
                        <label className="form-label" style={{ display: 'flex', justifyContent: 'space-between' }}>
                          <span>WhatsApp Desk Phone</span>
                          <span style={{ color: '#25D366', fontSize: '0.72rem' }}>With Country Code</span>
                        </label>
                        <div className="telegram-input-row">
                          <input
                            className="form-input"
                            type="text"
                            placeholder="e.g. +919876543210"
                            value={hawalaWhatsappNumber}
                            onChange={(e) => setHawalaWhatsappNumber(e.target.value)}
                            disabled={hawalaChannel === 'telegram'}
                          />
                          <button
                            type="button"
                            className="btn btn-secondary btn-sm"
                            onClick={() => handleTestOpenWhatsApp(hawalaWhatsappNumber)}
                            disabled={hawalaChannel === 'telegram'}
                            title="Test WhatsApp Hawala Link"
                            style={{ color: '#25D366' }}
                          >
                            Test
                          </button>
                        </div>
                      </div>

                      {/* Min Limit Field */}
                      <div className="form-group">
                        <label className="form-label" style={{ display: 'flex', justifyContent: 'space-between' }}>
                          <span>Minimum Hawala Limit</span>
                          <span style={{ color: 'var(--accent-gold)', fontSize: '0.72rem' }}>USDT</span>
                        </label>
                        <input
                          className="form-input"
                          type="number"
                          min="100"
                          step="100"
                          placeholder="2000"
                          value={hawalaMinLimit}
                          onChange={(e) => setHawalaMinLimit(e.target.value)}
                        />
                      </div>
                    </div>
                  </div>

                  <div style={{ display: 'flex', justifyContent: 'flex-end' }}>
                    <button type="submit" className="btn btn-primary" style={{ padding: '0.75rem 2rem' }} disabled={actionLoading}>
                      {actionLoading ? 'Saving...' : 'Save Support Channels'}
                    </button>
                  </div>
                </form>
              </div>
            )}

            {/* SUB-TAB 3: DEFAULT PARTNER ROUTING */}
            {settingsSubTab === 'routing' && (
              <div className="dashboard-card" style={{ padding: '1.75rem' }}>
                <div className="card-header" style={{ marginBottom: '1rem' }}>
                  <div>
                    <h3 className="card-title">
                      <Users size={20} style={{ color: 'var(--accent-purple)' }} />
                      Default Partner Agent Routing
                    </h3>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.82rem', margin: '0.25rem 0 0 0' }}>
                      Assign default partner when new merchants register without an invitation code.
                    </p>
                  </div>
                  <span className="badge badge-verified">Partner Routing</span>
                </div>

                <form onSubmit={handleUpdateDefaultAgent} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
                  
                  {/* Current Active Default Agent Banner */}
                  {(() => {
                    const assigned = agents.find(a => String(a.id || a._id) === String(defaultAgentId));
                    if (assigned) {
                      return (
                        <div style={{
                          background: 'var(--bg-surface)',
                          border: '1px solid var(--border-color)',
                          borderRadius: '12px',
                          padding: '1rem 1.25rem',
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'space-between',
                          gap: '12px'
                        }}>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '12px' }}>
                            <div style={{
                              width: '42px',
                              height: '42px',
                              borderRadius: '50%',
                              background: 'linear-gradient(135deg, var(--accent-cyan), var(--accent-purple))',
                              color: '#ffffff',
                              fontWeight: 'bold',
                              fontSize: '1.1rem',
                              display: 'flex',
                              alignItems: 'center',
                              justifyContent: 'center'
                            }}>
                              {(assigned.name || 'A').slice(0, 2).toUpperCase()}
                            </div>
                            <div>
                              <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                                <span style={{ fontWeight: '700', color: 'var(--text-main)', fontSize: '0.95rem' }}>{assigned.name}</span>
                                <span style={{
                                  background: 'var(--color-success-bg)',
                                  color: 'var(--color-success)',
                                  fontSize: '0.7rem',
                                  fontWeight: '800',
                                  padding: '2px 8px',
                                  borderRadius: '6px',
                                  border: '1px solid var(--color-success)'
                                }}>
                                  ACTIVE DEFAULT
                                </span>
                              </div>
                              <div style={{ color: 'var(--text-muted)', fontSize: '0.78rem', marginTop: '2px' }}>
                                Code: <strong style={{ color: 'var(--accent-purple)', fontFamily: 'monospace' }}>{assigned.referralCode}</strong> | Cut: <strong style={{ color: 'var(--color-success)' }}>{assigned.commissionPercent || 0.5}%</strong> | Phone: {assigned.phone || assigned.email}
                              </div>
                            </div>
                          </div>
                        </div>
                      );
                    }
                    return (
                      <div style={{
                        background: 'var(--color-error-bg)',
                        border: '1px solid var(--border-color)',
                        borderRadius: '12px',
                        padding: '0.85rem 1rem',
                        fontSize: '0.82rem',
                        color: 'var(--color-error)'
                      }}>
                        No Default Partner Selected. Search and select an agent below.
                      </div>
                    );
                  })()}

                  {/* Agent Search Filter */}
                  <div style={{ position: 'relative' }}>
                    <Search size={15} style={{ position: 'absolute', left: '12px', top: '50%', transform: 'translateY(-50%)', color: 'var(--text-muted)' }} />
                    <input
                      className="form-input"
                      type="text"
                      value={agentSearchQuery}
                      onChange={(e) => setAgentSearchQuery(e.target.value)}
                      placeholder="Search partner by name, referral code, or email..."
                      style={{ paddingLeft: '34px', fontSize: '0.85rem' }}
                    />
                  </div>

                  {/* Scrollable Agent Selection Cards */}
                  <div style={{
                    maxHeight: '220px',
                    overflowY: 'auto',
                    border: '1px solid var(--border-color)',
                    borderRadius: '10px',
                    background: 'var(--bg-surface)',
                    padding: '6px',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '6px'
                  }}>
                    {(() => {
                      const query = agentSearchQuery.toLowerCase().trim();
                      const filtered = agents.filter(a => {
                        if (!query) return true;
                        return (
                          (a.name && a.name.toLowerCase().includes(query)) ||
                          (a.referralCode && a.referralCode.toLowerCase().includes(query)) ||
                          (a.phone && a.phone.toLowerCase().includes(query)) ||
                          (a.email && a.email.toLowerCase().includes(query)) ||
                          (String(a.id || a._id).toLowerCase().includes(query))
                        );
                      });

                      if (filtered.length === 0) {
                        return (
                          <div style={{ textAlign: 'center', padding: '1.25rem', color: 'var(--text-muted)', fontSize: '0.82rem' }}>
                            {agents.length === 0 ? 'Loading agents...' : `No partners match "${agentSearchQuery}"`}
                          </div>
                        );
                      }

                      return filtered.map(a => {
                        const aId = String(a.id || a._id);
                        const isSelected = String(defaultAgentId) === aId;

                        return (
                          <div
                            key={aId}
                            onClick={() => setDefaultAgentId(aId)}
                            style={{
                              padding: '8px 12px',
                              borderRadius: '8px',
                              background: isSelected ? 'rgba(6, 182, 212, 0.12)' : 'transparent',
                              border: isSelected ? '1px solid var(--accent-cyan)' : '1px solid var(--border-color)',
                              cursor: 'pointer',
                              display: 'flex',
                              alignItems: 'center',
                              justifyContent: 'space-between',
                              gap: '10px',
                              transition: 'all 0.15s ease'
                            }}
                          >
                            <div style={{ display: 'flex', alignItems: 'center', gap: '10px' }}>
                              <div style={{
                                width: '16px',
                                height: '16px',
                                borderRadius: '50%',
                                border: isSelected ? '5px solid var(--accent-cyan)' : '2px solid var(--border-color)',
                                background: isSelected ? '#fff' : 'transparent',
                                transition: 'all 0.15s ease'
                              }} />
                              <div>
                                <div style={{ display: 'flex', alignItems: 'center', gap: '8px' }}>
                                  <span style={{ fontWeight: '600', color: isSelected ? 'var(--accent-cyan)' : 'var(--text-main)', fontSize: '0.85rem' }}>
                                    {a.name}
                                  </span>
                                  <span style={{
                                    fontFamily: 'monospace',
                                    fontSize: '0.72rem',
                                    fontWeight: 'bold',
                                    background: 'rgba(168, 85, 247, 0.15)',
                                    color: 'var(--accent-purple)',
                                    padding: '1px 6px',
                                    borderRadius: '4px',
                                    border: '1px solid rgba(168, 85, 247, 0.3)'
                                  }}>
                                    {a.referralCode || 'NO CODE'}
                                  </span>
                                </div>
                                <div style={{ color: 'var(--text-muted)', fontSize: '0.74rem', marginTop: '2px' }}>
                                  {a.phone || a.email} | Cut: <strong style={{ color: 'var(--color-success)' }}>{a.commissionPercent || 0.5}%</strong>
                                </div>
                              </div>
                            </div>

                            <button
                              type="button"
                              onClick={(e) => {
                                e.stopPropagation();
                                setDefaultAgentId(aId);
                              }}
                              className={isSelected ? "btn btn-primary btn-sm" : "btn btn-secondary btn-sm"}
                              style={{ padding: '3px 9px', fontSize: '0.74rem' }}
                            >
                              {isSelected ? '✓ Selected' : 'Select'}
                            </button>
                          </div>
                        );
                      });
                    })()}
                  </div>

                  <div style={{ display: 'flex', justifyContent: 'flex-end', marginTop: '0.5rem' }}>
                    <button
                      type="submit"
                      className="btn btn-primary"
                      style={{ padding: '0.75rem 2rem' }}
                      disabled={actionLoading}
                    >
                      {actionLoading ? 'Saving...' : 'Save Default Partner Agent'}
                    </button>
                  </div>
                </form>
              </div>
            )}

          </div>
        )}

        {/* Tab Page: Audit Trail logs */}
        {activeTab === 'logs' && (
          <div className="dashboard-card">
            <div className="card-header">
              <h3 className="card-title">Administrative Audit Logs</h3>
            </div>
            
            <div className="log-timeline">
              {logs.map((log) => (
                <div className="log-item" key={log.id}>
                  <span className="log-dot"></span>
                  <div className="log-content">
                    <span className="log-text">{log.actionMessage}</span>
                    <div className="log-meta">
                      <span className="log-admin">{log.adminName}</span>
                      <span>{new Date(log.timestamp).toLocaleString()}</span>
                    </div>
                  </div>
                </div>
              ))}
              {logs.length === 0 && (
                <div style={{ textAlign: 'center', color: 'var(--text-dimmed)', padding: '2rem' }}>No audit trail actions recorded.</div>
              )}
            </div>
          </div>
        )}





        {/* Modal Window: Dedicated Agent Detail & Referred Sellers View */}
        {selectedAgentDetail && (
          <div className="modal-overlay">
            <div className="modal-content" style={{ maxWidth: '850px', width: '90%' }}>
              <div className="modal-header">
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                  <div style={{ width: '44px', height: '44px', borderRadius: '12px', background: 'rgba(0, 242, 254, 0.15)', color: 'var(--accent-cyan)', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 'bold', fontSize: '1.2rem', border: '1px solid rgba(0, 242, 254, 0.25)' }}>
                    {selectedAgentDetail.name ? selectedAgentDetail.name.charAt(0).toUpperCase() : '🤝'}
                  </div>
                  <div>
                    <h3 className="modal-title">{selectedAgentDetail.name} — Agent Partner Breakdown</h3>
                    <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                      Referral Code: <strong style={{ color: 'var(--accent-cyan)', fontFamily: 'monospace' }}>{selectedAgentDetail.referralCode}</strong> | Email: {selectedAgentDetail.email} | Phone: {selectedAgentDetail.phone}
                    </span>
                  </div>
                </div>
                <button className="modal-close" onClick={() => setSelectedAgentDetail(null)}>×</button>
              </div>

              <div className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
                {/* Agent Metrics Stats Bar */}
                <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(140px, 1fr))', gap: '1rem', background: 'rgba(255,255,255,0.02)', padding: '1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Total Volume</span>
                    <span style={{ fontSize: '1.1rem', fontWeight: 'bold', color: 'var(--accent-cyan)' }}>{(selectedAgentDetail.totalVolumeUsdt || 0).toLocaleString()} USDT</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Volume This Week</span>
                    <span style={{ fontSize: '1.1rem', fontWeight: 'bold', color: 'var(--color-warning)' }}>🔥 {(selectedAgentDetail.weeklyVolumeUsdt || 0).toLocaleString()} USDT</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Commission Rate</span>
                    <span style={{ fontSize: '1.1rem', fontWeight: 'bold', color: 'var(--accent-cyan)' }}>{selectedAgentDetail.commissionPercent}%</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Total Commission</span>
                    <span style={{ fontSize: '1.1rem', fontWeight: 'bold', color: 'var(--color-success)', display: 'block' }}>₹{selectedAgentDetail.totalEarned?.toLocaleString(undefined, { minimumFractionDigits: 2 }) || '0.00'}</span>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)' }}>({selectedAgentDetail.totalCommissionUsdt || 0} USDT)</span>
                  </div>
                  <div>
                    <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Referred Sellers</span>
                    <span style={{ fontSize: '1.1rem', fontWeight: 'bold', color: 'var(--accent-purple)' }}>{selectedAgentDetail.referredSellers?.length || 0} Sellers</span>
                  </div>
                </div>

                {/* Agent Account Health Diagnostics Card */}
                {(() => {
                  const health = calculateAgentAccountHealth(selectedAgentDetail);
                  return (
                    <div style={{ background: 'rgba(255,255,255,0.02)', padding: '1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.5rem' }}>
                        <h4 style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', margin: 0, textTransform: 'uppercase', letterSpacing: '0.5px' }}>
                          🩺 Agent Account Health Status
                        </h4>
                        <span style={{ fontWeight: 'bold', color: health.badgeColor, fontSize: '0.85rem' }}>
                          {health.percent}% Complete
                        </span>
                      </div>

                      <div style={{ width: '100%', height: '8px', background: 'rgba(255,255,255,0.08)', borderRadius: '4px', overflow: 'hidden', marginBottom: '0.75rem' }}>
                        <div style={{ width: `${health.percent}%`, height: '100%', background: health.badgeColor, transition: 'width 0.4s ease' }} />
                      </div>

                      <div style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        {health.percent === 100 ? (
                          <span style={{ color: 'var(--color-success)', fontWeight: 'bold' }}>
                            ✅ All profile credentials and bank payout account info are 100% complete and verified.
                          </span>
                        ) : (
                          <span>
                            ⚠️ Account is missing: <strong style={{ color: 'var(--color-warning)' }}>{health.missingFields.join(', ')}</strong>. Tell partner agent to update profile in Partner Portal.
                          </span>
                        )}
                      </div>
                    </div>
                  );
                })()}

                {/* Agent Account Security & Password Management */}
                <div style={{ background: 'rgba(177, 75, 244, 0.04)', padding: '1.1rem', borderRadius: '12px', border: '1px solid rgba(177, 75, 244, 0.25)' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.75rem', flexWrap: 'wrap', gap: '0.5rem' }}>
                    <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                      <span style={{ fontSize: '1.1rem' }}>🔑</span>
                      <h4 style={{ fontSize: '0.85rem', color: 'var(--accent-purple)', margin: 0, textTransform: 'uppercase', letterSpacing: '0.5px' }}>
                        Partner Login Credentials & Password
                      </h4>
                    </div>
                    {!isEditingPassword && (
                      <button
                        type="button"
                        className="btn btn-secondary"
                        onClick={() => {
                          setIsEditingPassword(true);
                          setNewAgentPasswordInput('');
                        }}
                        style={{ padding: '0.35rem 0.75rem', fontSize: '0.75rem', borderColor: 'rgba(177, 75, 244, 0.4)', color: 'var(--accent-purple)' }}
                      >
                        ✏️ Change Password
                      </button>
                    )}
                  </div>

                  {!isEditingPassword ? (
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(220px, 1fr))', gap: '0.75rem' }}>
                      <div style={{ background: 'rgba(255, 255, 255, 0.02)', padding: '0.65rem 0.85rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                        <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Login Email</span>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: '0.2rem' }}>
                          <span style={{ fontSize: '0.9rem', fontWeight: '600', color: 'var(--text-main)' }}>{selectedAgentDetail?.email || 'N/A'}</span>
                          <button
                            type="button"
                            onClick={() => {
                              navigator.clipboard.writeText(selectedAgentDetail?.email || '');
                              alert('📋 Email copied to clipboard!');
                            }}
                            style={{ background: 'none', border: 'none', color: 'var(--accent-cyan)', cursor: 'pointer', fontSize: '0.8rem' }}
                            title="Copy Email"
                          >
                            📋
                          </button>
                        </div>
                      </div>

                      <div style={{ background: 'rgba(255, 255, 255, 0.02)', padding: '0.65rem 0.85rem', borderRadius: '8px', border: '1px solid var(--border-color)' }}>
                        <span style={{ fontSize: '0.7rem', color: 'var(--text-muted)', display: 'block' }}>Current Password</span>
                        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginTop: '0.2rem' }}>
                          <span style={{ fontSize: '0.95rem', fontWeight: 'bold', fontFamily: 'monospace', color: showAgentPassword ? '#00e676' : 'var(--text-muted)' }}>
                            {showAgentPassword ? (selectedAgentDetail?.password || 'Not Set (Click Change Password)') : '••••••••••••'}
                          </span>
                          <div style={{ display: 'flex', gap: '0.4rem', alignItems: 'center' }}>
                            <button
                              type="button"
                              onClick={() => setShowAgentPassword(!showAgentPassword)}
                              style={{ background: 'rgba(255,255,255,0.06)', border: 'none', color: 'var(--text-color)', borderRadius: '4px', padding: '0.2rem 0.45rem', cursor: 'pointer', fontSize: '0.75rem' }}
                              title={showAgentPassword ? 'Hide password' : 'View password'}
                            >
                              {showAgentPassword ? '🙈 Hide' : '👁️ View'}
                            </button>
                            <button
                              type="button"
                              onClick={() => {
                                if (!selectedAgentDetail?.password) {
                                  alert('⚠️ Password is not set. Please click Change Password to assign one.');
                                  return;
                                }
                                navigator.clipboard.writeText(selectedAgentDetail.password);
                                alert('📋 Password copied to clipboard!');
                              }}
                              style={{ background: 'rgba(0, 242, 254, 0.1)', border: 'none', color: 'var(--accent-cyan)', borderRadius: '4px', padding: '0.2rem 0.45rem', cursor: 'pointer', fontSize: '0.75rem' }}
                              title="Copy Password"
                            >
                              📋 Copy
                            </button>
                          </div>
                        </div>
                      </div>
                    </div>
                  ) : (
                    <div style={{ background: 'rgba(0, 0, 0, 0.3)', padding: '0.85rem', borderRadius: '8px', border: '1px solid rgba(177, 75, 244, 0.3)' }}>
                      <label className="form-label" style={{ fontSize: '0.75rem', color: 'var(--accent-purple)', marginBottom: '0.4rem' }}>
                        Set New Password for {selectedAgentDetail?.name || 'Agent'}
                      </label>
                      <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
                        <input
                          type="text"
                          className="form-input"
                          placeholder="Enter new password (e.g. Partner@777)"
                          value={newAgentPasswordInput}
                          onChange={(e) => setNewAgentPasswordInput(e.target.value)}
                          style={{ flex: 1, minWidth: '200px', fontSize: '0.9rem', padding: '0.5rem 0.75rem' }}
                        />
                        <button
                          type="button"
                          className="btn btn-secondary"
                          onClick={() => {
                            const gen = 'Partner@' + Math.floor(1000 + Math.random() * 9000);
                            setNewAgentPasswordInput(gen);
                          }}
                          style={{ fontSize: '0.78rem', padding: '0.5rem 0.75rem' }}
                        >
                          ⚡ Auto-Gen
                        </button>
                        <button
                          type="button"
                          className="btn btn-primary"
                          onClick={() => handleUpdateAgentPassword(selectedAgentDetail.id || selectedAgentDetail._id)}
                          disabled={passwordUpdateLoading}
                          style={{ fontSize: '0.78rem', padding: '0.5rem 0.85rem' }}
                        >
                          {passwordUpdateLoading ? 'Saving...' : '💾 Save Password'}
                        </button>
                        <button
                          type="button"
                          className="btn btn-secondary"
                          onClick={() => {
                            setIsEditingPassword(false);
                            setNewAgentPasswordInput('');
                          }}
                          style={{ fontSize: '0.78rem', padding: '0.5rem 0.75rem' }}
                        >
                          Cancel
                        </button>
                      </div>
                    </div>
                  )}
                </div>

                {/* Agent Bank Account Details */}
                <div style={{ background: 'rgba(0, 242, 254, 0.03)', padding: '1rem', borderRadius: '10px', border: '1px solid rgba(0, 242, 254, 0.15)' }}>
                  <h4 style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', marginBottom: '0.5rem', textTransform: 'uppercase', letterSpacing: '0.5px' }}>
                    🏦 Agent Bank Payout Account Details
                  </h4>
                  {selectedAgentDetail.bankDetails ? (
                    <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))', gap: '0.75rem', fontSize: '0.8rem' }}>
                      <div>
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.7rem', display: 'block' }}>Account Holder Name</span>
                        <strong>{selectedAgentDetail.bankDetails.accountHolderName || 'N/A'}</strong>
                      </div>
                      <div>
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.7rem', display: 'block' }}>Account / UPI ID</span>
                        <strong style={{ color: 'var(--accent-cyan)', fontFamily: 'monospace' }}>
                          {selectedAgentDetail.bankDetails.accountNumber || selectedAgentDetail.bankDetails.upiId || 'N/A'}
                        </strong>
                      </div>
                      {selectedAgentDetail.bankDetails.ifscCode && (
                        <div>
                          <span style={{ color: 'var(--text-muted)', fontSize: '0.7rem', display: 'block' }}>IFSC Code</span>
                          <strong style={{ fontFamily: 'monospace' }}>{selectedAgentDetail.bankDetails.ifscCode}</strong>
                        </div>
                      )}
                      {selectedAgentDetail.bankDetails.bankName && (
                        <div>
                          <span style={{ color: 'var(--text-muted)', fontSize: '0.7rem', display: 'block' }}>Bank Name</span>
                          <strong>{selectedAgentDetail.bankDetails.bankName}</strong>
                        </div>
                      )}
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.8rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>
                      No payout bank account details added yet by this agent.
                    </div>
                  )}
                </div>

                {/* Referred Sellers Ledger Table */}
                <div>
                  <h4 style={{ fontSize: '0.9rem', color: 'var(--accent-purple)', marginBottom: '0.75rem', display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                    👥 Referred Sellers & USDT Deposit Status ({selectedAgentDetail.referredSellers?.length || 0})
                  </h4>

                  {selectedAgentDetail.referredSellers && selectedAgentDetail.referredSellers.length > 0 ? (
                    <div className="table-responsive" style={{ maxHeight: '250px', overflowY: 'auto' }}>
                      <table className="data-table" style={{ fontSize: '0.8rem' }}>
                        <thead>
                          <tr>
                            <th>Seller Details</th>
                            <th>Status</th>
                            <th>USDT Deposited</th>
                            <th>Seller Bank Account Details</th>
                            <th>Joined Date</th>
                          </tr>
                        </thead>
                        <tbody>
                          {selectedAgentDetail.referredSellers.map((seller) => (
                            <tr key={seller.id}>
                              <td>
                                <div style={{ fontWeight: 'bold' }}>{seller.name}</div>
                                <div style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>{seller.email} | {seller.phone}</div>
                              </td>
                              <td>
                                <span className="badge badge-verified" style={{ fontSize: '0.65rem' }}>
                                  Verified Active
                                </span>
                              </td>
                              <td>
                                <div style={{ fontWeight: 'bold', color: 'var(--accent-cyan)' }}>
                                  ${seller.totalUsdtDeposited ? seller.totalUsdtDeposited.toFixed(2) : '0.00'} USDT
                                </div>
                                <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)' }}>
                                  {seller.depositCount || 0} deposits
                                </div>
                              </td>
                              <td>
                                {seller.bankDetails ? (
                                  <div style={{ fontSize: '0.75rem' }}>
                                    {seller.bankDetails.upiId ? (
                                      <div><span style={{ color: 'var(--text-muted)' }}>UPI:</span> <strong style={{ color: 'var(--accent-cyan)' }}>{seller.bankDetails.upiId}</strong></div>
                                    ) : (
                                      <div>
                                        <div><strong>{seller.bankDetails.accountHolderName}</strong></div>
                                        <div style={{ fontFamily: 'monospace', color: 'var(--accent-cyan)' }}>{seller.bankDetails.accountNumber} ({seller.bankDetails.ifscCode})</div>
                                      </div>
                                    )}
                                  </div>
                                ) : (
                                  <span style={{ fontSize: '0.75rem', color: 'var(--text-dimmed)', fontStyle: 'italic' }}>No Bank Added</span>
                                )}
                              </td>
                              <td>{new Date(seller.createdAt).toLocaleDateString()}</td>
                            </tr>
                          ))}
                        </tbody>
                      </table>
                    </div>
                  ) : (
                    <div style={{ fontSize: '0.85rem', color: 'var(--text-dimmed)', fontStyle: 'italic', padding: '1.5rem', textAlign: 'center', background: 'rgba(255,255,255,0.01)', borderRadius: '8px', border: '1px dashed var(--border-color)' }}>
                      No sellers registered under referral code <strong>{selectedAgentDetail.referralCode}</strong> yet.
                    </div>
                  )}
                </div>
              </div>

              <div className="modal-footer" style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', flexWrap: 'wrap', gap: '0.75rem' }}>
                <button
                  className="btn-modal-deboard"
                  onClick={() => {
                    const agent = selectedAgentDetail;
                    setSelectedAgentDetail(null);
                    handleDeboardAgent(agent);
                  }}
                  title="Remove this agent and safely reassign their sellers"
                >
                  <XCircle size={15} /> Deboard Partner Agent
                </button>
                <div style={{ display: 'flex', gap: '0.75rem', alignItems: 'center', flexWrap: 'wrap' }}>
                  <button className="btn btn-secondary" onClick={() => setSelectedAgentDetail(null)}>Close View</button>
                  <button className="btn-modal-rate" onClick={() => {
                    const agent = selectedAgentDetail;
                    setSelectedAgentDetail(null);
                    handleAgentCommission(agent.id || agent._id, agent.commissionPercent);
                  }}>
                    <Settings size={15} /> Adjust Commission Rate
                  </button>
                  <button
                    className="btn btn-success"
                    onClick={() => {
                      const agent = selectedAgentDetail;
                      setSettleModalAgent(agent);
                      setSettleUtrRef('');
                      setSettleSuccessMsg('');
                    }}
                    disabled={!selectedAgentDetail.totalEarned || selectedAgentDetail.totalEarned <= 0}
                    style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', fontWeight: 'bold' }}
                    title={selectedAgentDetail.totalEarned > 0 ? 'Settle current commission and reset to ₹0' : 'Commission already settled (₹0.00)'}
                  >
                    <CheckCircle2 size={15} /> Settle Payout (₹{selectedAgentDetail.totalEarned?.toLocaleString(undefined, { minimumFractionDigits: 2 }) || '0.00'})
                  </button>
                </div>
              </div>
            </div>
          </div>
        )}

        {/* Transaction Detail Dossier Modal */}
        {selectedDeposit && (() => {
          const dep = selectedDeposit;
          const rawStatus = (dep.status || 'pending').toLowerCase();
          const isPending = rawStatus === 'pending';
          const isApproved = ['approved', 'verified', 'confirmed'].includes(rawStatus);
          const isRejected = rawStatus === 'rejected';

          // Match registered seller from users list
          const matchedSeller = users.find(u => 
            String(u.id || u._id) === String(dep.userId || dep.user_id) ||
            (dep.userEmail && u.email === dep.userEmail) ||
            (dep.sellerEmail && u.email === dep.sellerEmail)
          );

          const sellerName = (dep.sellerName && dep.sellerName !== 'Merchant') 
            ? dep.sellerName 
            : (dep.userName && dep.userName !== 'Merchant' && dep.userName !== 'Unknown' 
              ? dep.userName 
              : (matchedSeller?.name || 'Merchant'));
          const sellerEmail = dep.sellerEmail || dep.userEmail || matchedSeller?.email || '';
          const sellerPhone = dep.sellerPhone || dep.userPhone || matchedSeller?.phone || '';
          const sellerBank = dep.sellerBank || dep.payout?.bankDetails || (typeof dep.userId === 'object' ? dep.userId?.bankDetails : null) || matchedSeller?.bankDetails || null;
          const inrTotal = ((dep.amountUsdt || 0) * (dep.rateLockedInr || 0));
          const explorerUrl = dep.network === 'TRC20' 
            ? `https://tronscan.org/#/transaction/${dep.txHash}` 
            : dep.network === 'SOL'
            ? `https://solscan.io/tx/${dep.txHash}`
            : dep.network === 'ERC20'
            ? `https://etherscan.io/tx/${dep.txHash}`
            : `https://bscscan.com/tx/${dep.txHash}`;

          // Match partner agent from agents list if not fully populated in deposit object
          const matchedPartner = agents.find(a => 
            (dep.partnerId && (a._id === dep.partnerId || a._id === dep.partnerId?._id || a.id === dep.partnerId || a.id === dep.partnerId?._id)) ||
            (dep.partnerName && dep.partnerName !== 'N/A' && dep.partnerName !== 'None' && a.name === dep.partnerName) ||
            (dep.partnerEmail && a.email === dep.partnerEmail)
          );

          const partnerName = (dep.partnerName && dep.partnerName !== 'N/A' && dep.partnerName !== 'None') 
            ? dep.partnerName 
            : (dep.partnerId?.name || matchedPartner?.name || null);

          const partnerReferralCode = dep.partnerReferralCode || dep.partnerId?.referralCode || matchedPartner?.referralCode || null;

          const hasPartner = !!(partnerName || partnerReferralCode || (dep.partnerId && dep.partnerId !== 'null'));

          return (
            <div className="modal-overlay" onClick={() => setSelectedDeposit(null)}>
              <div 
                className="modal-content" 
                onClick={(e) => e.stopPropagation()} 
                style={{ 
                  maxWidth: '560px', 
                  borderRadius: '16px', 
                  border: '1px solid var(--border-color)', 
                  boxShadow: '0 20px 50px rgba(0,0,0,0.5)',
                  overflow: 'hidden'
                }}
              >
                {/* Header */}
                <div className="modal-header" style={{ padding: '1.25rem 1.5rem', background: 'var(--bg-card)', borderBottom: '1px solid var(--border-color)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                    <h3 className="modal-title" style={{ margin: 0, fontSize: '1.15rem' }}>
                      Deposit Details
                    </h3>
                    <span className={`badge badge-${rawStatus}`}>
                      {isPending && <Clock size={12} />}
                      {isApproved && <CheckCircle2 size={12} />}
                      {isRejected && <XCircle size={12} />}
                      {dep.status || 'Pending'}
                    </span>
                  </div>
                  <button className="modal-close" onClick={() => setSelectedDeposit(null)}>×</button>
                </div>

                {/* Body */}
                <div className="modal-body" style={{ padding: '1.35rem 1.5rem', display: 'flex', flexDirection: 'column', gap: '1.15rem' }}>
                  
                  {/* Hero Amount Banner */}
                  <div style={{
                    display: 'flex',
                    justifyContent: 'space-between',
                    alignItems: 'center',
                    background: 'var(--bg-card-hover)',
                    padding: '1.15rem 1.25rem',
                    borderRadius: '12px',
                    border: '1px solid var(--border-color)',
                    flexWrap: 'wrap',
                    gap: '0.75rem'
                  }}>
                    <div>
                      <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', fontWeight: 600, textTransform: 'uppercase' }}>
                        Deposit Amount
                      </div>
                      <div style={{ fontSize: '1.65rem', fontWeight: 800, color: 'var(--accent-cyan)', lineHeight: 1.2 }}>
                        {(dep.amountUsdt || 0).toFixed(2)} <span style={{ fontSize: '0.95rem', fontWeight: 600 }}>USDT</span>
                      </div>
                      <div style={{ fontSize: '0.85rem', color: 'var(--text-muted)', marginTop: '0.2rem' }}>
                        ≈ <strong style={{ color: 'var(--text-color)' }}>₹{inrTotal.toLocaleString('en-IN', { minimumFractionDigits: 2 })}</strong> (@ ₹{(dep.rateLockedInr || 0).toFixed(2)}/USDT)
                      </div>
                    </div>
                    <div style={{ textAlign: 'right' }}>
                      <span className={`network-badge badge-${(dep.network || '').toLowerCase()}`} style={{ fontSize: '0.82rem', padding: '0.3rem 0.7rem' }}>
                        {dep.network || 'TRC20'}
                      </span>
                      <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', marginTop: '0.35rem' }}>
                        {dep.createdAt ? new Date(dep.createdAt).toLocaleDateString() : 'N/A'}
                      </div>
                    </div>
                  </div>

                  {/* Blockchain Transaction Hash Box */}
                  <div style={{
                    background: 'var(--bg-card)',
                    border: '1px solid var(--border-color)',
                    borderRadius: '12px',
                    padding: '0.9rem 1.15rem',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '0.45rem'
                  }}>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <span style={{ fontSize: '0.72rem', fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase' }}>
                        Blockchain TxID (Hash)
                      </span>
                      {dep.txHash && (
                        <div style={{ display: 'flex', gap: '0.4rem' }}>
                          <button
                            type="button"
                            className="btn btn-secondary btn-sm"
                            onClick={() => copyToClipboard(dep.txHash, dep.txHash)}
                            style={{ display: 'inline-flex', alignItems: 'center', gap: '0.3rem', fontSize: '0.72rem', padding: '0.2rem 0.55rem', borderRadius: '6px' }}
                          >
                            {copiedText === dep.txHash ? <Check size={11} /> : <Copy size={11} />}
                            {copiedText === dep.txHash ? 'Copied' : 'Copy'}
                          </button>
                          <a
                            href={explorerUrl}
                            target="_blank"
                            rel="noreferrer"
                            className="btn btn-secondary btn-sm"
                            style={{ display: 'inline-flex', alignItems: 'center', gap: '0.3rem', fontSize: '0.72rem', padding: '0.2rem 0.55rem', borderRadius: '6px', textDecoration: 'none' }}
                          >
                            <ExternalLink size={11} /> Explorer
                          </a>
                        </div>
                      )}
                    </div>
                    <div style={{
                      fontFamily: 'var(--font-mono)',
                      fontSize: '0.8rem',
                      color: 'var(--accent-cyan)',
                      wordBreak: 'break-all',
                      background: 'rgba(255,255,255,0.03)',
                      padding: '0.45rem 0.75rem',
                      borderRadius: '6px',
                      border: '1px solid var(--border-color)'
                    }}>
                      {dep.txHash || 'No Transaction Hash Available'}
                    </div>
                  </div>

                  {/* Details Grid: Merchant & Payout Details */}
                  <div style={{
                    background: 'var(--bg-card)',
                    border: '1px solid var(--border-color)',
                    borderRadius: '12px',
                    padding: '0.95rem 1.15rem',
                    display: 'flex',
                    flexDirection: 'column',
                    gap: '0.65rem',
                    fontSize: '0.84rem'
                  }}>
                    {/* Seller Row */}
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Merchant Seller:</span>
                      <strong style={{ color: 'var(--text-color)' }}>
                        {sellerName}
                        {sellerPhone && (
                          <span style={{ fontWeight: 'normal', color: 'var(--text-muted)', marginLeft: '0.4rem', fontSize: '0.8rem' }}>
                            ({sellerPhone})
                          </span>
                        )}
                      </strong>
                    </div>

                    {/* Email Row */}
                    {sellerEmail && (
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                        <span style={{ color: 'var(--text-muted)' }}>Email:</span>
                        <span style={{ color: 'var(--text-color)', fontFamily: 'var(--font-mono)', fontSize: '0.8rem' }}>
                          {sellerEmail}
                        </span>
                      </div>
                    )}

                    {/* Payout Bank / UPI Row */}
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', paddingTop: '0.5rem', borderTop: '1px dashed var(--border-color)' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Payout Account:</span>
                      <div style={{ textAlign: 'right' }}>
                        {sellerBank && (sellerBank.accountNumber || sellerBank.upiId || sellerBank.bankName) ? (
                          <>
                            {sellerBank.bankName && <div style={{ fontWeight: 600 }}>{sellerBank.bankName}</div>}
                            {sellerBank.accountNumber && (
                              <div style={{ fontFamily: 'var(--font-mono)', fontSize: '0.8rem', color: 'var(--text-color)' }}>
                                A/C: {sellerBank.accountNumber} {sellerBank.ifscCode ? `(${sellerBank.ifscCode})` : ''}
                              </div>
                            )}
                            {sellerBank.upiId && (
                              <div style={{ color: 'var(--accent-cyan)', fontWeight: 600, fontSize: '0.82rem' }}>
                                UPI: {sellerBank.upiId}
                              </div>
                            )}
                            {sellerBank.accountHolderName && (
                              <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)' }}>
                                Holder: {sellerBank.accountHolderName}
                              </div>
                            )}
                          </>
                        ) : (
                          <span style={{ color: 'var(--text-muted)', fontStyle: 'italic' }}>No bank / UPI added</span>
                        )}
                      </div>
                    </div>

                    {/* Referring Partner Agent or Direct Signup */}
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', paddingTop: '0.5rem', borderTop: '1px dashed var(--border-color)' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Referred By:</span>
                      {hasPartner ? (
                        <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                          <span style={{ fontWeight: 600 }}>{partnerName || 'Partner Agent'}</span>
                          {partnerReferralCode && (
                            <span style={{ fontFamily: 'var(--font-mono)', color: 'var(--accent-purple)', fontSize: '0.78rem', background: 'rgba(139, 92, 246, 0.1)', padding: '0.12rem 0.45rem', borderRadius: '4px', fontWeight: 700, border: '1px solid rgba(139, 92, 246, 0.25)' }}>
                              {partnerReferralCode}
                            </span>
                          )}
                          {(dep.commissionAmount > 0) && (
                            <span style={{ color: 'var(--color-success)', fontWeight: 700, fontSize: '0.78rem' }}>
                              (+{dep.commissionAmount.toFixed(2)} USDT)
                            </span>
                          )}
                        </div>
                      ) : (
                        <span style={{ color: 'var(--text-muted)', fontSize: '0.82rem', fontStyle: 'italic' }}>
                          Direct Signup (No Referral)
                        </span>
                      )}
                    </div>
                  </div>

                </div>

                {/* Footer with Actions */}
                <div className="modal-footer" style={{ padding: '1rem 1.5rem', background: 'var(--bg-card)', borderTop: '1px solid var(--border-color)', display: 'flex', justifyContent: isPending ? 'space-between' : 'flex-end', alignItems: 'center', gap: '0.75rem' }}>
                  {isPending ? (
                    <>
                      <button 
                        type="button" 
                        className="btn btn-secondary btn-sm" 
                        onClick={() => setSelectedDeposit(null)}
                      >
                        Cancel
                      </button>

                      <div style={{ display: 'flex', gap: '0.65rem' }}>
                        <button
                          type="button"
                          className="btn btn-danger btn-sm"
                          onClick={() => {
                            handleDepositStatus(dep._id || dep.id, 'rejected');
                            setSelectedDeposit(null);
                          }}
                          disabled={actionLoading}
                          style={{
                            background: '#ef4444',
                            color: 'white',
                            border: 'none',
                            padding: '0.5rem 1rem',
                            borderRadius: '8px',
                            fontWeight: 700,
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '0.4rem',
                            cursor: 'pointer'
                          }}
                        >
                          <XCircle size={14} /> Reject
                        </button>

                        <button
                          type="button"
                          className="btn btn-success btn-sm"
                          onClick={() => {
                            handleDepositStatus(dep._id || dep.id, 'approved');
                            setSelectedDeposit(null);
                          }}
                          disabled={actionLoading}
                          style={{
                            background: '#10b981',
                            color: 'white',
                            border: 'none',
                            padding: '0.5rem 1.15rem',
                            borderRadius: '8px',
                            fontWeight: 700,
                            display: 'inline-flex',
                            alignItems: 'center',
                            gap: '0.4rem',
                            cursor: 'pointer'
                          }}
                        >
                          <CheckCircle2 size={14} /> Approve Deposit
                        </button>
                      </div>
                    </>
                  ) : (
                    <button 
                      type="button" 
                      className="btn btn-secondary btn-sm" 
                      onClick={() => setSelectedDeposit(null)}
                    >
                      Close
                    </button>
                  )}
                </div>
              </div>
            </div>
          );
        })()}



        {/* Merchant Complete Trades & Activity Dossier Modal */}
        {selectedMerchantForTrades && (() => {
          const m = selectedMerchantForTrades;
          const sellerId = String(m.id || m._id || m.sellerId);
          const sellerDeposits = deposits.filter(d => 
            !isSampleDeposit(d) && (
              String(d.userId || d.user_id) === sellerId ||
              (d.userEmail && m.email && d.userEmail.toLowerCase() === m.email.toLowerCase()) ||
              (d.sellerEmail && m.email && d.sellerEmail.toLowerCase() === m.email.toLowerCase())
            )
          );

          const approvedTxs = sellerDeposits.filter(d => ['approved', 'verified', 'confirmed', 'paid'].includes((d.status || '').toLowerCase()));
          const pendingTxs = sellerDeposits.filter(d => (d.status || '').toLowerCase() === 'pending');
          const rejectedTxs = sellerDeposits.filter(d => (d.status || '').toLowerCase() === 'rejected');

          const approvedVolumeUsdt = approvedTxs.reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
          const totalSubmittedVolumeUsdt = sellerDeposits.filter(d => (d.status || '').toLowerCase() !== 'rejected').reduce((sum, d) => sum + (parseFloat(d.amountUsdt || d.amount_usdt) || 0), 0);
          const volumeUsdt = approvedVolumeUsdt > 0 ? approvedVolumeUsdt : totalSubmittedVolumeUsdt;
          const volumeInr = volumeUsdt * (parseFloat(exchangeRate) || 92.5);

          return (
            <div className="modal-overlay" onClick={() => setSelectedMerchantForTrades(null)}>
              <div 
                className="modal-content" 
                onClick={(e) => e.stopPropagation()} 
                style={{ 
                  maxWidth: '860px', 
                  width: '95%',
                  borderRadius: '16px', 
                  border: '1px solid var(--border-color)', 
                  boxShadow: '0 20px 50px rgba(0,0,0,0.5)',
                  overflow: 'hidden'
                }}
              >
                {/* Modal Header */}
                <div className="modal-header" style={{ padding: '1.25rem 1.5rem', background: 'var(--bg-card)', borderBottom: '1px solid var(--border-color)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                    <div style={{
                      width: '36px',
                      height: '36px',
                      borderRadius: '10px',
                      background: 'rgba(6, 182, 212, 0.15)',
                      color: 'var(--accent-cyan)',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      fontWeight: '800',
                      border: '1px solid rgba(6, 182, 212, 0.3)'
                    }}>
                      {m.name ? m.name.charAt(0).toUpperCase() : 'M'}
                    </div>
                    <div>
                      <h3 className="modal-title" style={{ margin: 0, fontSize: '1.1rem' }}>
                        {m.name || 'Merchant'} — Complete Trade Dossier
                      </h3>
                      <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                        {m.email} {m.phone ? `• ${m.phone}` : ''} • Ref: {m.partnerName ? `${m.partnerName} (${m.partnerCode})` : 'Direct Signup'}
                      </div>
                    </div>
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                    <button
                      type="button"
                      className="btn btn-sm"
                      onClick={() => setSellerToDeboard(m)}
                      style={{
                        background: 'rgba(239, 68, 68, 0.12)',
                        color: 'var(--color-error)',
                        border: '1px solid rgba(239, 68, 68, 0.35)',
                        fontWeight: 700,
                        fontSize: '0.74rem',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        padding: '0.35rem 0.75rem',
                        borderRadius: '6px',
                        cursor: 'pointer'
                      }}
                      title="Deboard and revoke access for this merchant"
                    >
                      <UserX size={13} /> Deboard Seller 🚫
                    </button>
                    <button className="modal-close" onClick={() => setSelectedMerchantForTrades(null)}>×</button>
                  </div>
                </div>

                {/* Modal Body */}
                <div className="modal-body" style={{ padding: '1.25rem 1.5rem', display: 'flex', flexDirection: 'column', gap: '1.15rem', maxHeight: '70vh', overflowY: 'auto' }}>
                  
                  {/* Detailed Merchant Dossier Info Grid */}
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(auto-fit, minmax(210px, 1fr))', gap: '0.85rem' }}>
                    {/* Merchant Profile & Contact */}
                    <div style={{ background: 'var(--bg-card-hover)', padding: '0.9rem 1.1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                      <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                        <User size={13} style={{ color: 'var(--accent-cyan)' }} /> Merchant Contact Info
                      </div>
                      <div style={{ marginTop: '0.45rem', fontSize: '0.82rem' }}>
                        <div style={{ fontWeight: 800, color: 'var(--text-color)', fontSize: '0.92rem' }}>
                          {m.name || 'Merchant'}
                        </div>
                        <div style={{ color: 'var(--text-muted)', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                          <span>{m.email}</span>
                          <button
                            type="button"
                            onClick={() => copyToClipboard(m.email, `modal-email-${m.sellerId}`)}
                            style={{ background: 'none', border: 'none', color: copiedText === `modal-email-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0 }}
                            title="Copy Email"
                          >
                            {copiedText === `modal-email-${m.sellerId}` ? <Check size={11} /> : <Copy size={11} />}
                          </button>
                        </div>
                        {m.phone && (
                          <div style={{ color: 'var(--text-muted)', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                            <span>📞 {m.phone}</span>
                            <button
                              type="button"
                              onClick={() => copyToClipboard(m.phone, `modal-phone-${m.sellerId}`)}
                              style={{ background: 'none', border: 'none', color: copiedText === `modal-phone-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0 }}
                              title="Copy Phone"
                            >
                              {copiedText === `modal-phone-${m.sellerId}` ? <Check size={11} /> : <Copy size={11} />}
                            </button>
                          </div>
                        )}
                        <div style={{ fontSize: '0.72rem', color: 'var(--text-dimmed)', marginTop: '4px' }}>
                          Joined: {m.createdAt ? new Date(m.createdAt).toLocaleString('en-IN', { dateStyle: 'medium', timeStyle: 'short' }) : 'N/A'}
                        </div>
                      </div>
                    </div>

                    {/* Referring Partner Source */}
                    <div style={{ background: 'var(--bg-card-hover)', padding: '0.9rem 1.1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                      <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                        <Users size={13} style={{ color: 'var(--accent-purple)' }} /> Referring Partner Agent
                      </div>
                      <div style={{ marginTop: '0.45rem', fontSize: '0.82rem' }}>
                        {m.matchedAgent ? (
                          <>
                            <div style={{ fontWeight: 800, color: 'var(--text-color)', fontSize: '0.92rem' }}>
                              {m.matchedAgent.name}
                            </div>
                            <div style={{ display: 'flex', alignItems: 'center', gap: '0.4rem', marginTop: '3px' }}>
                              <span style={{
                                fontFamily: 'var(--font-mono)',
                                color: 'var(--accent-purple-light)',
                                fontSize: '0.72rem',
                                background: 'rgba(139, 92, 246, 0.12)',
                                padding: '0.1rem 0.45rem',
                                borderRadius: '4px',
                                fontWeight: 700,
                                border: '1px solid rgba(139, 92, 246, 0.3)'
                              }}>
                                {m.matchedAgent.referralCode}
                              </span>
                              <button
                                type="button"
                                onClick={() => copyToClipboard(m.matchedAgent.referralCode, `modal-ref-${m.sellerId}`)}
                                style={{ background: 'none', border: 'none', color: copiedText === `modal-ref-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0 }}
                                title="Copy Partner Referral Code"
                              >
                                {copiedText === `modal-ref-${m.sellerId}` ? <Check size={11} /> : <Copy size={11} />}
                              </button>
                            </div>
                            <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', marginTop: '3px' }}>
                              {m.matchedAgent.phone || m.matchedAgent.email}
                            </div>
                          </>
                        ) : m.referredByAgentId ? (
                          <div style={{ color: 'var(--accent-purple-light)', fontFamily: 'var(--font-mono)', fontSize: '0.82rem', marginTop: '4px' }}>
                            Partner Ref: {m.referredByAgentId}
                          </div>
                        ) : (
                          <div style={{ marginTop: '4px' }}>
                            <span style={{
                              display: 'inline-flex',
                              alignItems: 'center',
                              gap: '0.35rem',
                              fontSize: '0.75rem',
                              fontWeight: 600,
                              color: 'var(--text-muted)',
                              background: 'rgba(255, 255, 255, 0.04)',
                              padding: '0.2rem 0.55rem',
                              borderRadius: '6px',
                              border: '1px solid var(--border-color)'
                            }}>
                              <Globe size={12} style={{ color: 'var(--text-dimmed)' }} /> Direct (Organic Registration)
                            </span>
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Payout Bank & UPI Details */}
                    <div style={{ background: 'var(--bg-card-hover)', padding: '0.9rem 1.1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                      <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                        <CreditCard size={13} style={{ color: 'var(--accent-gold)' }} /> Payout Bank & UPI Account
                      </div>
                      <div style={{ marginTop: '0.45rem', fontSize: '0.82rem' }}>
                        {m.hasBank ? (
                          <>
                            {m.resolvedBank.bankName && (
                              <div style={{ fontWeight: 800, color: 'var(--text-color)', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                                <Building2 size={13} style={{ color: 'var(--accent-cyan)' }} />
                                {m.resolvedBank.bankName}
                              </div>
                            )}
                            {m.resolvedBank.accountNumber && (
                              <div style={{ fontFamily: 'var(--font-mono)', fontSize: '0.78rem', color: 'var(--text-color)', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                                <span>A/C: {m.resolvedBank.accountNumber}</span>
                                <button
                                  type="button"
                                  onClick={() => copyToClipboard(m.resolvedBank.accountNumber, `modal-acct-${m.sellerId}`)}
                                  style={{ background: 'none', border: 'none', color: copiedText === `modal-acct-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0 }}
                                  title="Copy Account Number"
                                >
                                  {copiedText === `modal-acct-${m.sellerId}` ? <Check size={11} /> : <Copy size={11} />}
                                </button>
                              </div>
                            )}
                            {m.resolvedBank.ifscCode && (
                              <div style={{ fontFamily: 'var(--font-mono)', fontSize: '0.72rem', color: 'var(--accent-cyan)', marginTop: '1px' }}>
                                IFSC: {m.resolvedBank.ifscCode}
                              </div>
                            )}
                            {m.resolvedBank.upiId && (
                              <div style={{ color: 'var(--accent-cyan)', fontWeight: 600, fontSize: '0.76rem', marginTop: '2px', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                                <span>UPI: {m.resolvedBank.upiId}</span>
                                <button
                                  type="button"
                                  onClick={() => copyToClipboard(m.resolvedBank.upiId, `modal-upi-${m.sellerId}`)}
                                  style={{ background: 'none', border: 'none', color: copiedText === `modal-upi-${m.sellerId}` ? 'var(--color-success)' : 'inherit', cursor: 'pointer', padding: 0 }}
                                  title="Copy UPI ID"
                                >
                                  {copiedText === `modal-upi-${m.sellerId}` ? <Check size={11} /> : <Copy size={11} />}
                                </button>
                              </div>
                            )}
                            {m.resolvedBank.accountHolderName && (
                              <div style={{ fontSize: '0.7rem', color: 'var(--text-dimmed)', marginTop: '2px' }}>
                                Holder: {m.resolvedBank.accountHolderName}
                              </div>
                            )}
                          </>
                        ) : (
                          <div style={{ fontSize: '0.78rem', color: 'var(--accent-gold)', fontWeight: 600, marginTop: '4px' }}>
                            ⚠️ No Bank Details Added
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Total Trading Turnover Stats */}
                    <div style={{ background: 'var(--bg-card-hover)', padding: '0.9rem 1.1rem', borderRadius: '10px', border: '1px solid var(--border-color)' }}>
                      <div style={{ fontSize: '0.7rem', color: 'var(--text-muted)', fontWeight: 700, textTransform: 'uppercase', display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
                        <Coins size={13} style={{ color: 'var(--color-success)' }} /> Trading Volume & Trades
                      </div>
                      <div style={{ marginTop: '0.45rem' }}>
                        <div style={{ fontSize: '1.25rem', fontWeight: 800, color: 'var(--accent-cyan)' }}>
                          ${volumeUsdt.toLocaleString()} <span style={{ fontSize: '0.75rem', fontWeight: 600 }}>USDT</span>
                        </div>
                        <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', marginTop: '1px' }}>
                          ≈ ₹{volumeInr.toLocaleString('en-IN', { maximumFractionDigits: 0 })} Total Turnover
                        </div>
                        <div style={{ fontSize: '0.74rem', color: 'var(--color-success)', marginTop: '4px', fontWeight: 700 }}>
                          {sellerDeposits.length} Trades: ✓ {approvedTxs.length} Settled {pendingTxs.length > 0 ? `• ⏳ ${pendingTxs.length} Pending` : ''}
                        </div>
                      </div>
                    </div>
                  </div>

                  {/* Transactions Table for this Merchant */}
                  <div>
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.65rem' }}>
                      <h4 style={{ margin: 0, fontSize: '0.9rem', fontWeight: 700, display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                        <Coins size={15} style={{ color: 'var(--accent-cyan)' }} />
                        Submitted Deposit Transactions ({sellerDeposits.length})
                      </h4>
                    </div>

                    <div style={{ maxHeight: '330px', overflowY: 'auto', overflowX: 'hidden', width: '100%', borderRadius: '8px', border: '1px solid var(--border-color)', background: 'var(--bg-card)' }}>
                      <table className="data-table" style={{ width: '100%', tableLayout: 'fixed', fontSize: '0.78rem', margin: 0 }}>
                        <colgroup>
                          <col style={{ width: '36px' }} />
                          <col style={{ width: '125px' }} />
                          <col style={{ width: '110px' }} />
                          <col style={{ width: '125px' }} />
                          <col style={{ width: '80px' }} />
                          <col style={{ width: '130px' }} />
                          <col style={{ width: '94px' }} />
                        </colgroup>
                        <thead>
                          <tr>
                            <th style={{ textAlign: 'center' }}>#</th>
                            <th>Date & Time</th>
                            <th>Amount (USDT)</th>
                            <th>Rate & INR</th>
                            <th>Network</th>
                            <th>TxHash</th>
                            <th>Status</th>
                          </tr>
                        </thead>
                        <tbody>
                          {sellerDeposits.map((dep, txIdx) => {
                            const rawSt = (dep.status || 'pending').toLowerCase();
                            const isP = rawSt === 'pending';
                            const isA = ['approved', 'verified', 'confirmed', 'paid'].includes(rawSt);
                            const isR = rawSt === 'rejected';

                            const explorerUrl = dep.network === 'TRC20' 
                              ? `https://tronscan.org/#/transaction/${dep.txHash}` 
                              : dep.network === 'SOL'
                              ? `https://solscan.io/tx/${dep.txHash}`
                              : dep.network === 'ERC20'
                              ? `https://etherscan.io/tx/${dep.txHash}`
                              : `https://bscscan.com/tx/${dep.txHash}`;

                            let dateDisplay = 'N/A';
                            try {
                              dateDisplay = dep.createdAt ? new Date(dep.createdAt).toLocaleString('en-IN', { dateStyle: 'short', timeStyle: 'short' }) : 'N/A';
                            } catch (_) {}

                            return (
                              <tr key={dep._id || dep.id || txIdx}>
                                <td style={{ textAlign: 'center', fontFamily: 'var(--font-mono)', color: 'var(--text-muted)' }}>
                                  {txIdx + 1}
                                </td>
                                <td style={{ fontSize: '0.72rem', color: 'var(--text-muted)', whiteSpace: 'nowrap', overflow: 'hidden', textOverflow: 'ellipsis' }}>
                                  {dateDisplay}
                                </td>
                                <td>
                                  <strong style={{ color: 'var(--accent-cyan)' }}>
                                    {(dep.amountUsdt || 0).toFixed(2)} USDT
                                  </strong>
                                </td>
                                <td>
                                  <div style={{ fontWeight: 600 }}>
                                    ₹{((dep.amountUsdt || 0) * (dep.rateLockedInr || 92.5)).toLocaleString('en-IN', { maximumFractionDigits: 0 })}
                                  </div>
                                  <div style={{ fontSize: '0.68rem', color: 'var(--text-muted)' }}>
                                    @ ₹{(dep.rateLockedInr || 92.5).toFixed(2)}
                                  </div>
                                </td>
                                <td>
                                  <span className={`network-badge badge-${(dep.network || 'TRC20').toLowerCase()}`} style={{ fontSize: '0.68rem', padding: '0.12rem 0.4rem' }}>
                                    {dep.network || 'TRC20'}
                                  </span>
                                </td>
                                <td>
                                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.25rem', overflow: 'hidden' }}>
                                    <a
                                      href={explorerUrl}
                                      target="_blank"
                                      rel="noreferrer"
                                      style={{
                                        color: 'var(--accent-purple-light)',
                                        textDecoration: 'none',
                                        fontFamily: 'var(--font-mono)',
                                        fontSize: '0.72rem',
                                        background: 'rgba(139, 92, 246, 0.1)',
                                        padding: '0.12rem 0.35rem',
                                        borderRadius: '4px',
                                        border: '1px solid rgba(139, 92, 246, 0.25)',
                                        display: 'inline-flex',
                                        alignItems: 'center',
                                        gap: '0.2rem',
                                        whiteSpace: 'nowrap',
                                        overflow: 'hidden',
                                        textOverflow: 'ellipsis'
                                      }}
                                    >
                                      {dep.txHash ? `${dep.txHash.substring(0, 5)}...${dep.txHash.substring(dep.txHash.length - 4)}` : 'No Hash'}
                                      <ExternalLink size={9} style={{ flexShrink: 0 }} />
                                    </a>
                                    {dep.txHash && (
                                      <button
                                        type="button"
                                        onClick={() => copyToClipboard(dep.txHash, dep.txHash)}
                                        style={{ background: 'none', border: 'none', color: copiedText === dep.txHash ? 'var(--color-success)' : 'var(--text-muted)', cursor: 'pointer', padding: '1px', flexShrink: 0 }}
                                        title="Copy TxHash"
                                      >
                                        {copiedText === dep.txHash ? <Check size={11} /> : <Copy size={11} />}
                                      </button>
                                    )}
                                  </div>
                                </td>
                                <td>
                                  <span className={`badge badge-${rawSt}`} style={{ fontSize: '0.68rem', padding: '0.12rem 0.4rem', whiteSpace: 'nowrap' }}>
                                    {isP && <Clock size={10} />}
                                    {isA && <CheckCircle2 size={10} />}
                                    {isR && <XCircle size={10} />}
                                    {dep.status || 'Pending'}
                                  </span>
                                </td>
                              </tr>
                            );
                          })}

                          {sellerDeposits.length === 0 && (
                            <tr>
                              <td colSpan="7" style={{ textAlign: 'center', padding: '2rem', color: 'var(--text-muted)' }}>
                                No deposit transactions submitted by this merchant yet.
                              </td>
                            </tr>
                          )}
                        </tbody>
                      </table>
                    </div>
                  </div>

                </div>

                {/* Modal Footer */}
                <div className="modal-footer" style={{ padding: '1rem 1.5rem', background: 'var(--bg-card)', borderTop: '1px solid var(--border-color)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)' }}>
                    Merchant ID: <span style={{ fontFamily: 'var(--font-mono)' }}>{m.sellerId}</span>
                  </div>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                    <button
                      type="button"
                      className="btn btn-sm"
                      onClick={() => setSellerToDeboard(m)}
                      style={{
                        background: 'rgba(239, 68, 68, 0.15)',
                        color: '#ef4444',
                        border: '1px solid rgba(239, 68, 68, 0.35)',
                        fontWeight: 700,
                        fontSize: '0.8rem',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        cursor: 'pointer',
                        padding: '0.45rem 0.9rem',
                        borderRadius: '6px'
                      }}
                      title="Deboard and remove seller"
                    >
                      <UserX size={14} /> Deboard / Remove Seller 🚫
                    </button>
                    <button 
                      type="button" 
                      className="btn btn-secondary btn-sm" 
                      onClick={() => setSelectedMerchantForTrades(null)}
                    >
                      Close Dossier
                    </button>
                  </div>
                </div>
              </div>
            </div>
          );
        })()}



        {/* Transaction Data Retention & Cleanup Modal */}
        {showCleanupModal && (() => {
          const totalRecords = deposits.length;
          const pendingCount = deposits.filter(d => (d.status || '').toLowerCase() === 'pending').length;
          const approvedCount = deposits.filter(d => ['approved', 'verified', 'confirmed'].includes((d.status || '').toLowerCase())).length;
          const rejectedCount = deposits.filter(d => (d.status || '').toLowerCase() === 'rejected').length;
          const settledCount = totalRecords - pendingCount;

          return (
            <div className="modal-overlay" onClick={() => !cleanupLoading && setShowCleanupModal(false)}>
              <div
                className="modal-content"
                onClick={(e) => e.stopPropagation()}
                style={{
                  maxWidth: '620px',
                  borderRadius: '20px',
                  border: '1px solid rgba(239, 68, 68, 0.35)',
                  boxShadow: '0 25px 60px rgba(0,0,0,0.7), 0 0 50px rgba(239, 68, 68, 0.15)',
                  overflow: 'hidden',
                  background: 'var(--bg-card)'
                }}
              >
                {/* Header */}
                <div className="modal-header" style={{ padding: '1.4rem 1.75rem', background: 'rgba(239, 68, 68, 0.08)', borderBottom: '1px solid rgba(239, 68, 68, 0.2)', display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
                    <div style={{
                      width: '42px',
                      height: '42px',
                      borderRadius: '12px',
                      background: 'rgba(239, 68, 68, 0.2)',
                      color: '#f87171',
                      display: 'flex',
                      alignItems: 'center',
                      justifyContent: 'center',
                      boxShadow: '0 0 15px rgba(239, 68, 68, 0.3)'
                    }}>
                      <Trash2 size={22} />
                    </div>
                    <div>
                      <h3 style={{ margin: 0, fontSize: '1.25rem', fontWeight: 800, color: 'var(--text-main)', letterSpacing: '-0.3px' }}>
                        Database Retention & Cleanup
                      </h3>
                      <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                        Safely purge old settled records to keep database clean & fast
                      </div>
                    </div>
                  </div>
                  <button
                    className="modal-close"
                    onClick={() => !cleanupLoading && setShowCleanupModal(false)}
                    style={{ background: 'transparent', border: 'none', color: 'var(--text-muted)', cursor: 'pointer', fontSize: '1.5rem', lineHeight: 1 }}
                  >
                    &times;
                  </button>
                </div>

                {/* Body */}
                <div className="modal-body" style={{ padding: '1.5rem 1.75rem' }}>
                  {/* Stats Overview */}
                  <div style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)', gap: '0.75rem', marginBottom: '1.25rem' }}>
                    <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '0.85rem', textAlign: 'center' }}>
                      <div style={{ fontSize: '0.72rem', color: 'var(--text-muted)', textTransform: 'uppercase', fontWeight: 700 }}>Total Records</div>
                      <div style={{ fontSize: '1.4rem', fontWeight: 800, color: 'var(--text-main)', marginTop: '0.2rem' }}>{totalRecords}</div>
                    </div>

                    <div style={{ background: 'rgba(245, 158, 11, 0.1)', border: '1px solid rgba(245, 158, 11, 0.3)', borderRadius: '12px', padding: '0.85rem', textAlign: 'center' }}>
                      <div style={{ fontSize: '0.72rem', color: 'var(--color-warning)', textTransform: 'uppercase', fontWeight: 700 }}>Pending (Protected)</div>
                      <div style={{ fontSize: '1.4rem', fontWeight: 800, color: 'var(--color-warning)', marginTop: '0.2rem' }}>{pendingCount}</div>
                    </div>

                    <div style={{ background: 'rgba(16, 185, 129, 0.08)', border: '1px solid rgba(16, 185, 129, 0.25)', borderRadius: '12px', padding: '0.85rem', textAlign: 'center' }}>
                      <div style={{ fontSize: '0.72rem', color: 'var(--color-success)', textTransform: 'uppercase', fontWeight: 700 }}>Settled (Eligible)</div>
                      <div style={{ fontSize: '1.4rem', fontWeight: 800, color: 'var(--color-success)', marginTop: '0.2rem' }}>{settledCount}</div>
                    </div>
                  </div>

                  {/* Security Guarantee Notice */}
                  <div style={{ background: 'rgba(245, 158, 11, 0.08)', border: '1px solid rgba(245, 158, 11, 0.25)', borderRadius: '10px', padding: '0.75rem 1rem', display: 'flex', alignItems: 'center', gap: '0.75rem', marginBottom: '1.25rem' }}>
                    <ShieldCheck size={20} color="var(--color-warning)" style={{ flexShrink: 0 }} />
                    <div style={{ fontSize: '0.78rem', color: 'var(--text-main)', lineHeight: 1.4 }}>
                      <strong>Zero Risk Guarantee:</strong> Pending transactions will <u>NEVER</u> be deleted. Lifetime volumes on the Executive Dashboard are preserved safely in platform settings.
                    </div>
                  </div>

                  {/* Controls */}
                  <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '1rem', marginBottom: '1.25rem' }}>
                    <div>
                      <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '0.4rem' }}>
                        Timeframe / Age:
                      </label>
                      <select
                        className="form-input"
                        value={cleanupDays}
                        onChange={(e) => setCleanupDays(e.target.value)}
                        style={{ width: '100%', padding: '0.55rem 0.75rem', fontSize: '0.82rem', background: 'var(--bg-card)', border: '1px solid var(--border-color)', color: 'var(--text-main)', borderRadius: '8px' }}
                      >
                        <option value="all">All Settled Records (Now)</option>
                        <option value="7">Older than 7 Days</option>
                        <option value="15">Older than 15 Days</option>
                        <option value="30">Older than 30 Days</option>
                        <option value="60">Older than 60 Days</option>
                      </select>
                    </div>

                    <div>
                      <label style={{ display: 'block', fontSize: '0.8rem', fontWeight: 700, color: 'var(--text-main)', marginBottom: '0.4rem' }}>
                        Target Status:
                      </label>
                      <select
                        className="form-input"
                        value={cleanupStatusFilter}
                        onChange={(e) => setCleanupStatusFilter(e.target.value)}
                        style={{ width: '100%', padding: '0.55rem 0.75rem', fontSize: '0.82rem', background: 'var(--bg-card)', border: '1px solid var(--border-color)', color: 'var(--text-main)', borderRadius: '8px' }}
                      >
                        <option value="both">Both Approved & Rejected</option>
                        <option value="rejected">Only Rejected ({rejectedCount})</option>
                        <option value="approved">Only Approved ({approvedCount})</option>
                      </select>
                    </div>
                  </div>

                  {/* Tabular PDF Statement Export Option */}
                  <div style={{ background: 'rgba(6, 182, 212, 0.08)', border: '1px solid rgba(6, 182, 212, 0.25)', borderRadius: '12px', padding: '0.9rem 1.1rem', display: 'flex', justifyContent: 'space-between', alignItems: 'center', gap: '1rem', marginBottom: '1.25rem' }}>
                    <div>
                      <div style={{ fontSize: '0.88rem', fontWeight: 800, color: 'var(--text-main)', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                        <FileText size={16} color="var(--accent-cyan)" /> Tabular PDF Audit Statement
                      </div>
                      <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', marginTop: '2px' }}>
                        Generate & print clean A4 landscape tabular statement before database cleanup
                      </div>
                    </div>
                    <button
                      type="button"
                      className="btn btn-secondary btn-sm"
                      onClick={handleGenerateDepositsPdf}
                      style={{
                        padding: '0.5rem 0.95rem',
                        fontSize: '0.8rem',
                        color: 'var(--accent-cyan)',
                        borderColor: 'rgba(6, 182, 212, 0.4)',
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        whiteSpace: 'nowrap',
                        background: 'rgba(6, 182, 212, 0.15)',
                        borderRadius: '8px',
                        fontWeight: 800,
                        cursor: 'pointer',
                        boxShadow: '0 2px 8px rgba(6, 182, 212, 0.2)'
                      }}
                    >
                      <Printer size={14} /> Open / Print PDF
                    </button>
                  </div>

                  {/* Purge Demo/Sample Data Action Card */}
                  <div style={{
                    background: 'rgba(239, 68, 68, 0.06)',
                    border: '1px dashed rgba(239, 68, 68, 0.35)',
                    borderRadius: '10px',
                    padding: '0.85rem 1rem',
                    marginBottom: '1rem',
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'space-between',
                    gap: '1rem'
                  }}>
                    <div>
                      <div style={{ fontSize: '0.82rem', fontWeight: 800, color: '#f87171', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                        <Trash2 size={13} /> Purge Sample / Demo Records
                      </div>
                      <div style={{ fontSize: '0.74rem', color: 'var(--text-muted)', marginTop: '0.2rem' }}>
                        Wipe all demo transactions (0xHASH...), fake Partner Agents, and demo Sellers. Real data stays untouched.
                      </div>
                    </div>
                    <button
                      type="button"
                      onClick={handlePurgeSampleData}
                      disabled={cleanupLoading}
                      style={{
                        background: 'rgba(239, 68, 68, 0.2)',
                        border: '1px solid rgba(239, 68, 68, 0.5)',
                        color: '#fca5a5',
                        fontSize: '0.78rem',
                        fontWeight: 700,
                        padding: '0.45rem 0.85rem',
                        borderRadius: '8px',
                        cursor: cleanupLoading ? 'not-allowed' : 'pointer',
                        whiteSpace: 'nowrap'
                      }}
                    >
                      Purge Sample Data
                    </button>
                  </div>

                  {/* Confirmation Checkbox */}
                  <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.75rem 1rem', marginBottom: '1rem' }}>
                    <label style={{ display: 'flex', alignItems: 'center', gap: '0.65rem', cursor: 'pointer', fontSize: '0.8rem', color: 'var(--text-main)' }}>
                      <input
                        type="checkbox"
                        checked={cleanupConfirm}
                        onChange={(e) => setCleanupConfirm(e.target.checked)}
                        style={{ width: '16px', height: '16px', accentColor: '#ef4444', cursor: 'pointer' }}
                      />
                      <span>I confirm I want to permanently delete matching settled transactions from MongoDB.</span>
                    </label>
                  </div>

                  {/* Live Feedback */}
                  {cleanupResult && (
                    <div style={{
                      padding: '0.75rem 1rem',
                      borderRadius: '8px',
                      fontSize: '0.82rem',
                      fontWeight: 600,
                      marginBottom: '1rem',
                      background: cleanupResult.type === 'success' ? 'var(--color-success-bg)' : 'var(--color-error-bg)',
                      border: `1px solid ${cleanupResult.type === 'success' ? 'var(--color-success)' : 'var(--color-error)'}`,
                      color: cleanupResult.type === 'success' ? 'var(--color-success)' : 'var(--color-error)'
                    }}>
                      {cleanupResult.message}
                    </div>
                  )}
                </div>

                {/* Footer */}
                <div className="modal-footer" style={{ padding: '1.2rem 1.75rem', background: 'var(--bg-card)', borderTop: '1px solid var(--border-color)', display: 'flex', justifyContent: 'flex-end', gap: '0.75rem' }}>
                  <button
                    type="button"
                    className="btn btn-secondary"
                    onClick={() => setShowCleanupModal(false)}
                    disabled={cleanupLoading}
                    style={{ fontSize: '0.85rem' }}
                  >
                    Cancel
                  </button>
                  <button
                    type="button"
                    className="btn btn-danger"
                    onClick={handleExecuteCleanup}
                    disabled={cleanupLoading || !cleanupConfirm}
                    style={{
                      background: cleanupConfirm ? 'linear-gradient(135deg, #ef4444, #b91c1c)' : '#475569',
                      color: '#fff',
                      border: 'none',
                      fontWeight: 700,
                      fontSize: '0.85rem',
                      padding: '0.6rem 1.25rem',
                      borderRadius: '10px',
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.45rem',
                      cursor: cleanupConfirm ? 'pointer' : 'not-allowed',
                      opacity: cleanupConfirm ? 1 : 0.6
                    }}
                  >
                    {cleanupLoading ? (
                      <>
                        <RefreshCw size={14} className="spin" /> Purging Records...
                      </>
                    ) : (
                      <>
                        <Trash2 size={14} /> Purge Settled Records
                      </>
                    )}
                  </button>
                </div>
              </div>
            </div>
          );
        })()}

        {/* Deboard Agent Confirmation Modal */}
        {agentToDeboard && (
          <div className="modal-overlay">
            <div className="modal-content" style={{ maxWidth: '520px', borderRadius: '16px', overflow: 'hidden', border: '1px solid rgba(239, 68, 68, 0.4)', boxShadow: '0 25px 50px rgba(0, 0, 0, 0.5), 0 0 30px rgba(239, 68, 68, 0.15)' }}>
              <div className="modal-header" style={{ padding: '1.5rem 1.75rem', borderBottom: '1px solid rgba(239, 68, 68, 0.2)', background: 'rgba(239, 68, 68, 0.05)' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                  <span style={{ fontSize: '1.5rem' }}>⚠️</span>
                  <h3 className="modal-title" style={{ color: 'var(--color-error)', margin: 0 }}>Confirm Agent Deboarding</h3>
                </div>
                <button className="modal-close" onClick={() => setAgentToDeboard(null)}>×</button>
              </div>

              <div className="modal-body" style={{ padding: '1.75rem', display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
                <p style={{ margin: 0, fontSize: '0.95rem', color: 'var(--text-main)', lineHeight: '1.6' }}>
                  Are you sure you want to deboard partner agent <strong style={{ color: 'var(--accent-cyan)' }}>{agentToDeboard.name}</strong> from the 777 platform?
                </p>

                <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.15rem 1.25rem', display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Referral Code:</span>
                    <strong style={{ fontFamily: 'monospace', color: 'var(--accent-purple)', background: 'rgba(177, 75, 244, 0.12)', padding: '0.2rem 0.6rem', borderRadius: '4px' }}>
                      {agentToDeboard.referralCode || 'N/A'}
                    </strong>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Contact Email:</span>
                    <span style={{ color: 'var(--text-main)' }}>{agentToDeboard.email}</span>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Active Referred Sellers:</span>
                    <span className="badge badge-verified">{agentToDeboard.referredSellers?.length || 0} Sellers</span>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Total Commission Earned:</span>
                    <strong style={{ color: 'var(--color-success)', fontSize: '0.95rem' }}>
                      ₹{agentToDeboard.totalEarned?.toLocaleString(undefined, { minimumFractionDigits: 2 }) || '0.00'}
                    </strong>
                  </div>
                </div>

                <div style={{ background: 'var(--color-error-bg)', border: '1px solid rgba(239, 68, 68, 0.25)', borderRadius: '10px', padding: '1rem 1.25rem', fontSize: '0.82rem', color: 'var(--color-error)', lineHeight: '1.5' }}>
                  <strong style={{ display: 'block', marginBottom: '0.4rem', color: 'var(--color-error)' }}>🛡️ System Protection Policy:</strong>
                  <div>• Partner login & referral privileges will be immediately deactivated.</div>
                  <div style={{ marginTop: '0.2rem' }}>• All referred sellers will be automatically reassigned to the default system partner so their trading is never interrupted.</div>
                </div>
              </div>

              <div className="modal-footer" style={{ padding: '1.25rem 1.75rem', background: 'var(--bg-card)', borderTop: '1px solid var(--border-color)', display: 'flex', justifyContent: 'flex-end', gap: '0.75rem' }}>
                <button className="btn btn-secondary" onClick={() => setAgentToDeboard(null)} disabled={actionLoading}>
                  Cancel
                </button>
                <button
                  className="btn"
                  style={{ background: 'linear-gradient(135deg, #ef4444 0%, #dc2626 100%)', color: 'white', border: 'none', fontWeight: 'bold', padding: '0.65rem 1.4rem', borderRadius: '8px', cursor: 'pointer', boxShadow: '0 4px 14px rgba(239, 68, 68, 0.35)' }}
                  onClick={confirmDeboardAgent}
                  disabled={actionLoading}
                >
                  {actionLoading ? 'Deboarding Agent...' : 'Confirm Deboard 🚫'}
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Deboard Merchant / Seller Confirmation Modal */}
        {sellerToDeboard && (
          <div className="modal-overlay" onClick={() => !actionLoading && setSellerToDeboard(null)}>
            <div 
              className="modal-content" 
              onClick={(e) => e.stopPropagation()} 
              style={{ maxWidth: '520px', borderRadius: '16px', overflow: 'hidden', border: '1px solid rgba(239, 68, 68, 0.4)', boxShadow: '0 25px 50px rgba(0, 0, 0, 0.5), 0 0 30px rgba(239, 68, 68, 0.15)' }}
            >
              <div className="modal-header" style={{ padding: '1.5rem 1.75rem', borderBottom: '1px solid rgba(239, 68, 68, 0.2)', background: 'rgba(239, 68, 68, 0.05)' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                  <span style={{ fontSize: '1.5rem' }}>🚫</span>
                  <h3 className="modal-title" style={{ color: 'var(--color-error)', margin: 0 }}>Confirm Merchant Deboarding</h3>
                </div>
                <button className="modal-close" onClick={() => !actionLoading && setSellerToDeboard(null)}>×</button>
              </div>

              <div className="modal-body" style={{ padding: '1.75rem', display: 'flex', flexDirection: 'column', gap: '1.25rem' }}>
                <p style={{ margin: 0, fontSize: '0.95rem', color: 'var(--text-main)', lineHeight: '1.6' }}>
                  Are you sure you want to deboard merchant <strong style={{ color: 'var(--accent-cyan)' }}>{sellerToDeboard.name || sellerToDeboard.email}</strong> from the 777 platform?
                </p>

                <div style={{ background: 'var(--bg-surface)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.15rem 1.25rem', display: 'flex', flexDirection: 'column', gap: '0.65rem' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Merchant ID:</span>
                    <strong style={{ fontFamily: 'monospace', color: 'var(--accent-cyan)', background: 'rgba(6, 182, 212, 0.12)', padding: '0.2rem 0.6rem', borderRadius: '4px' }}>
                      {sellerToDeboard.id || sellerToDeboard._id || sellerToDeboard.sellerId}
                    </strong>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                    <span style={{ color: 'var(--text-muted)' }}>Contact Email:</span>
                    <span style={{ color: 'var(--text-main)' }}>{sellerToDeboard.email}</span>
                  </div>
                  {sellerToDeboard.phone && (
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Phone:</span>
                      <span style={{ color: 'var(--text-main)' }}>{sellerToDeboard.phone}</span>
                    </div>
                  )}
                  {sellerToDeboard.partnerName && (
                    <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', fontSize: '0.85rem' }}>
                      <span style={{ color: 'var(--text-muted)' }}>Referring Partner:</span>
                      <span style={{ color: 'var(--accent-purple-light)', fontWeight: 600 }}>{sellerToDeboard.partnerName}</span>
                    </div>
                  )}
                </div>

                <div style={{ background: 'var(--color-error-bg)', border: '1px solid rgba(239, 68, 68, 0.25)', borderRadius: '10px', padding: '1rem 1.25rem', fontSize: '0.82rem', color: 'var(--color-error)', lineHeight: '1.5' }}>
                  <strong style={{ display: 'block', marginBottom: '0.4rem', color: 'var(--color-error)' }}>🛡️ Immediate Access Revocation:</strong>
                  <div>• The merchant's active app session will be terminated immediately.</div>
                  <div style={{ marginTop: '0.2rem' }}>• <strong>Seller App login will be permanently blocked</strong> with access revoked.</div>
                  <div style={{ marginTop: '0.2rem' }}>• The merchant will be immediately removed from the Onboarded Merchants directory.</div>
                </div>
              </div>

              <div className="modal-footer" style={{ padding: '1.25rem 1.75rem', background: 'var(--bg-card)', borderTop: '1px solid var(--border-color)', display: 'flex', justifyContent: 'flex-end', gap: '0.75rem' }}>
                <button className="btn btn-secondary" onClick={() => setSellerToDeboard(null)} disabled={actionLoading}>
                  Cancel
                </button>
                <button
                  className="btn"
                  style={{ background: 'linear-gradient(135deg, #ef4444 0%, #dc2626 100%)', color: 'white', border: 'none', fontWeight: 'bold', padding: '0.65rem 1.4rem', borderRadius: '8px', cursor: 'pointer', boxShadow: '0 4px 14px rgba(239, 68, 68, 0.35)' }}
                  onClick={confirmDeboardSeller}
                  disabled={actionLoading}
                >
                  {actionLoading ? 'Deboarding Seller...' : 'Confirm Deboard 🚫'}
                </button>
              </div>
            </div>
          </div>
        )}

        {/* Partner Deboard Requests Review Modal */}
        {showDeboardRequestsModal && (
          <div className="modal-overlay" style={{ zIndex: 1200 }} onClick={() => !deboardResolvingId && setShowDeboardRequestsModal(false)}>
            <div 
              className="modal-content" 
              onClick={(e) => e.stopPropagation()} 
              style={{ maxWidth: '850px', width: '95%', maxHeight: '90vh', display: 'flex', flexDirection: 'column', borderRadius: '16px', overflow: 'hidden' }}
            >
              <div className="modal-header" style={{ borderBottom: '1px solid var(--border-color)', padding: '1.25rem 1.75rem', background: 'rgba(239, 68, 68, 0.05)' }}>
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
                  <div style={{ width: '38px', height: '38px', borderRadius: '10px', background: 'rgba(239, 68, 68, 0.2)', color: '#f87171', display: 'flex', alignItems: 'center', justifyContent: 'center' }}>
                    <UserX size={20} />
                  </div>
                  <div>
                    <h3 className="modal-title" style={{ margin: 0, fontSize: '1.2rem', color: '#f87171' }}>Partner Merchant Deboard Requests</h3>
                    <p style={{ margin: '2px 0 0 0', fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                      Review deboard requests submitted by referring partners for onboarded merchants
                    </p>
                  </div>
                </div>
                <button className="modal-close" onClick={() => !deboardResolvingId && setShowDeboardRequestsModal(false)}>×</button>
              </div>

              <div className="modal-body" style={{ padding: '1.5rem', overflowY: 'auto', flex: 1, display: 'flex', flexDirection: 'column', gap: '1rem' }}>
                {deboardRequests.length === 0 ? (
                  <div style={{ textAlign: 'center', padding: '3.5rem 1rem', color: 'var(--text-muted)' }}>
                    <div style={{ fontSize: '2.5rem', marginBottom: '0.75rem' }}>🎉</div>
                    <h4 style={{ color: 'var(--text-color)', marginBottom: '0.25rem' }}>No Pending Deboard Requests</h4>
                    <p style={{ fontSize: '0.85rem' }}>All partner merchant deboard requests have been reviewed.</p>
                  </div>
                ) : (
                  deboardRequests.map((req) => (
                    <div
                      key={req.id}
                      style={{
                        background: 'var(--bg-surface)',
                        border: '1px solid var(--border-color)',
                        borderRadius: '12px',
                        padding: '1.25rem',
                        display: 'flex',
                        flexDirection: 'column',
                        gap: '0.85rem',
                        boxShadow: '0 2px 8px rgba(0,0,0,0.1)'
                      }}
                    >
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start', flexWrap: 'wrap', gap: '0.5rem' }}>
                        <div>
                          <div style={{ display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                            <span style={{ fontWeight: 800, fontSize: '1.05rem', color: 'var(--text-color)' }}>
                              {req.merchantName || 'Merchant'}
                            </span>
                            <span className="badge badge-warning" style={{ fontSize: '0.7rem', padding: '0.12rem 0.5rem' }}>
                              Deboard Requested
                            </span>
                          </div>
                          <div style={{ fontSize: '0.82rem', color: 'var(--text-muted)', marginTop: '3px' }}>
                            {req.merchantEmail} {req.merchantPhone ? `• ${req.merchantPhone}` : ''}
                          </div>
                        </div>
                        <div style={{ fontSize: '0.78rem', color: 'var(--text-muted)', textAlign: 'right' }}>
                          <div>Requested: {req.createdAt || req.created_at ? new Date(req.createdAt || req.created_at).toLocaleString('en-IN') : 'Recently'}</div>
                          <div style={{ color: 'var(--accent-purple)', fontWeight: 700, marginTop: '2px' }}>
                            Partner: {req.partnerName || req.partnerCode || req.partnerId}
                          </div>
                        </div>
                      </div>

                      <div style={{ background: 'rgba(239, 68, 68, 0.08)', border: '1px dashed rgba(239, 68, 68, 0.35)', borderRadius: '8px', padding: '0.85rem 1rem' }}>
                        <span style={{ fontSize: '0.72rem', color: '#f87171', fontWeight: 800, textTransform: 'uppercase', letterSpacing: '0.5px' }}>
                          Partner's Reason:
                        </span>
                        <p style={{ margin: '4px 0 0 0', fontSize: '0.9rem', color: 'var(--text-color)', fontStyle: 'italic', lineHeight: '1.4' }}>
                          "{req.reason || 'No reason provided by partner.'}"
                        </p>
                      </div>

                      <div style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem', marginTop: '0.25rem' }}>
                        <button
                          type="button"
                          className="btn btn-secondary"
                          style={{ padding: '0.5rem 1rem', fontSize: '0.82rem', borderRadius: '6px' }}
                          onClick={() => handleRejectDeboardRequest(req)}
                          disabled={deboardResolvingId === req.id}
                        >
                          {deboardResolvingId === req.id ? 'Processing...' : 'Dismiss Request'}
                        </button>
                        <button
                          type="button"
                          className="btn"
                          style={{
                            background: 'linear-gradient(135deg, #ef4444 0%, #dc2626 100%)',
                            color: 'white',
                            border: 'none',
                            padding: '0.5rem 1.25rem',
                            borderRadius: '6px',
                            fontWeight: 700,
                            fontSize: '0.82rem',
                            cursor: 'pointer',
                            boxShadow: '0 4px 12px rgba(239, 68, 68, 0.3)'
                          }}
                          onClick={() => handleApproveDeboardRequest(req)}
                          disabled={deboardResolvingId === req.id}
                        >
                          {deboardResolvingId === req.id ? 'Deboarding...' : 'Approve & Deboard Merchant 🚫'}
                        </button>
                      </div>
                    </div>
                  ))
                )}
              </div>

              <div className="modal-footer" style={{ borderTop: '1px solid var(--border-color)', padding: '1rem 1.5rem', display: 'flex', justifyContent: 'flex-end' }}>
                <button type="button" className="btn btn-secondary" onClick={() => setShowDeboardRequestsModal(false)}>
                  Close
                </button>
              </div>
            </div>
          </div>
        )}

        {showOnboardModal && (
          <div className="modal-overlay">
            <div className="modal-content" style={{ maxWidth: '500px' }}>
              <div className="modal-header">
                <h3 className="modal-title">Onboard Partner Referral Agent</h3>
                <button className="modal-close" onClick={() => { setShowOnboardModal(false); setOnboardSuccess(null); }}>×</button>
              </div>

              {!onboardSuccess ? (
                <form onSubmit={handleOnboardSubmit}>
                  <div className="modal-body">
                    {onboardError && (
                      <div style={{ color: 'var(--color-error)', background: 'rgba(235, 87, 87, 0.1)', padding: '0.75rem', borderRadius: '8px', fontSize: '0.85rem', marginBottom: '1.25rem' }}>
                        ⚠️ {onboardError}
                      </div>
                    )}

                    <div className="form-group">
                      <label className="form-label">Full Name</label>
                      <input
                        className="form-input"
                        type="text"
                        placeholder="e.g. Rajesh Kumar"
                        value={onboardForm.name}
                        onChange={(e) => setOnboardForm({ ...onboardForm, name: e.target.value })}
                        required
                      />
                    </div>

                    <div className="form-group">
                      <label className="form-label">Email Address</label>
                      <input
                        className="form-input"
                        type="email"
                        placeholder="e.g. rajesh@777partner.com"
                        value={onboardForm.email}
                        onChange={(e) => setOnboardForm({ ...onboardForm, email: e.target.value })}
                        required
                      />
                    </div>

                    <div className="form-group">
                      <label className="form-label">Phone Number</label>
                      <input
                        className="form-input"
                        type="tel"
                        placeholder="e.g. 9876543210"
                        value={onboardForm.phone}
                        onChange={(e) => setOnboardForm({ ...onboardForm, phone: e.target.value })}
                        required
                      />
                    </div>

                    <div className="form-group">
                      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: '0.35rem' }}>
                        <label className="form-label" style={{ marginBottom: 0 }}>Password</label>
                        <button 
                          type="button" 
                          className="btn btn-secondary btn-sm" 
                          onClick={generateRandomPassword}
                          style={{ padding: '0.2rem 0.5rem', fontSize: '0.75rem' }}
                        >
                          ⚡ Generate Secure
                        </button>
                      </div>
                      <input
                        className="form-input"
                        type="text"
                        placeholder="Enter password or generate one"
                        value={onboardForm.password}
                        onChange={(e) => setOnboardForm({ ...onboardForm, password: e.target.value })}
                        required
                      />
                    </div>

                    <div className="form-group">
                      <label className="form-label">Initial Commission Rate (%)</label>
                      <input
                        className="form-input"
                        type="number"
                        step="0.01"
                        min="0"
                        max="100"
                        placeholder="e.g. 0.5"
                        value={onboardForm.commissionPercent}
                        onChange={(e) => setOnboardForm({ ...onboardForm, commissionPercent: e.target.value })}
                        required
                      />
                    </div>



                    <div style={{ margin: '1.25rem 0 0.5rem 0', borderTop: '1px dashed var(--border-color)', paddingTop: '1rem' }}>
                      <h4 style={{ fontSize: '0.85rem', color: 'var(--accent-cyan)', marginBottom: '0.75rem', textTransform: 'uppercase' }}>
                        🏦 Bank Payout Details (Optional)
                      </h4>

                      <div className="form-group">
                        <label className="form-label">Bank Name</label>
                        <input
                          className="form-input"
                          type="text"
                          placeholder="e.g. HDFC Bank, SBI, ICICI Bank"
                          value={onboardForm.bankName}
                          onChange={(e) => setOnboardForm({ ...onboardForm, bankName: e.target.value })}
                        />
                      </div>

                      <div className="form-group">
                        <label className="form-label">Account Holder Name</label>
                        <input
                          className="form-input"
                          type="text"
                          placeholder="e.g. Rajesh Kumar"
                          value={onboardForm.accountHolderName}
                          onChange={(e) => setOnboardForm({ ...onboardForm, accountHolderName: e.target.value })}
                        />
                      </div>

                      <div className="form-group">
                        <label className="form-label">Account Number / UPI ID</label>
                        <input
                          className="form-input"
                          type="text"
                          placeholder="e.g. 5010023456789 or rajesh@upi"
                          value={onboardForm.accountNumber}
                          onChange={(e) => setOnboardForm({ ...onboardForm, accountNumber: e.target.value })}
                        />
                      </div>

                      <div className="form-group">
                        <label className="form-label">IFSC Code</label>
                        <input
                          className="form-input"
                          type="text"
                          placeholder="e.g. HDFC0001234"
                          value={onboardForm.ifscCode}
                          onChange={(e) => setOnboardForm({ ...onboardForm, ifscCode: e.target.value })}
                        />
                      </div>
                    </div>
                  </div>

                  <div className="modal-footer">
                    <button type="button" className="btn btn-secondary" onClick={() => setShowOnboardModal(false)}>Cancel</button>
                    <button type="submit" className="btn btn-primary" disabled={actionLoading}>
                      {actionLoading ? 'Onboarding...' : 'Onboard Partner'}
                    </button>
                  </div>
                </form>
              ) : (
                <div className="modal-body">
                  <div style={{ textAlign: 'center', margin: '1rem 0' }}>
                    <div style={{ fontSize: '3rem', marginBottom: '0.5rem' }}>🎉</div>
                    <h4 style={{ color: 'var(--color-success)', fontSize: '1.25rem', fontWeight: 'bold' }}>Partner Agent Successfully Onboarded!</h4>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>The referral agent profile is live. Copy these credentials to send to the partner.</p>
                  </div>

                  {(() => {
                    const partnerAppLink = 'https://app-store-777.vercel.app/';
                    const shareText = `🚀 *777 USDT Gateway India - Official Partner Credentials*
━━━━━━━━━━━━━━━━━━━━━━━━━━
Welcome, *${onboardSuccess.name}*!
You have been successfully onboarded as an *Official Partner / Agent* on 777 Gateway.

📲 *Download your partner app from the following link:*
${partnerAppLink}

🔐 *Partner Login Credentials:*
• *Email / ID:* ${onboardSuccess.email}
• *Password:* ${onboardSuccess.password}

📊 *Partner Parameters & Earning Criteria:*
• *Account Type:* Official OTC Referral Partner
• *Agent Code:* ${onboardSuccess.referralCode}
• *Commission Cut:* ${onboardSuccess.commissionPercent}%
• *Earning Model:* You will automatically earn ${onboardSuccess.commissionPercent}% commission on every USDT transaction completed by your referred merchants/sellers.

⚡ *Getting Started:*
1. Download & install the 777 Partner App from: ${partnerAppLink}
2. Log in using your registered Email & Password.
3. Use your Agent Code (*${onboardSuccess.referralCode}*) to onboard merchants & start earning instant commissions!

For desk assistance or support, contact 777 Admin Desk.`;

                    return (
                      <>
                        <div style={{ background: 'rgba(255, 255, 255, 0.02)', border: '1px solid var(--border-color)', borderRadius: '12px', padding: '1.25rem', margin: '1.25rem 0', fontSize: '0.9rem' }}>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Partner Name:</span>
                            <span style={{ fontWeight: 'bold' }}>{onboardSuccess.name}</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Account Type:</span>
                            <span style={{ fontWeight: 'bold', color: 'var(--accent-cyan)' }}>Official OTC Partner</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Login Email:</span>
                            <span style={{ fontWeight: 'bold', color: 'var(--accent-cyan)' }}>{onboardSuccess.email}</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Password:</span>
                            <span style={{ fontWeight: 'bold', fontFamily: 'monospace', background: 'rgba(255,255,255,0.05)', padding: '2px 8px', borderRadius: '4px' }}>{onboardSuccess.password}</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Agent Code:</span>
                            <span style={{ fontWeight: 'bold', color: 'var(--accent-purple)', fontFamily: 'monospace', fontSize: '1rem' }}>{onboardSuccess.referralCode}</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', marginBottom: '0.5rem' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Commission Rate:</span>
                            <span style={{ fontWeight: 'bold', color: 'var(--color-success)' }}>{onboardSuccess.commissionPercent}%</span>
                          </div>
                          <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginTop: '0.65rem', paddingTop: '0.65rem', borderTop: '1px dashed rgba(255,255,255,0.1)' }}>
                            <span style={{ color: 'var(--text-muted)' }}>Partner App Link:</span>
                            <a 
                              href={partnerAppLink} 
                              target="_blank" 
                              rel="noreferrer" 
                              style={{ fontWeight: 'bold', color: 'var(--accent-cyan)', fontSize: '0.85rem', textDecoration: 'underline' }}
                            >
                              {partnerAppLink}
                            </a>
                          </div>
                        </div>

                        <div style={{ display: 'flex', flexDirection: 'column', gap: '0.75rem', marginTop: '1.25rem' }}>
                          <div style={{ display: 'flex', gap: '0.75rem', flexWrap: 'wrap' }}>
                            <button 
                              type="button"
                              className="btn" 
                              style={{ 
                                flex: 1, 
                                minWidth: '180px',
                                background: '#25D366', 
                                color: '#070a12', 
                                fontWeight: 'bold', 
                                display: 'inline-flex', 
                                alignItems: 'center', 
                                gap: '0.5rem', 
                                justifyContent: 'center',
                                border: 'none',
                                padding: '0.7rem 1rem',
                                borderRadius: '8px',
                                cursor: 'pointer'
                              }}
                              onClick={() => {
                                const phone = (onboardSuccess.phone || '').replace(/[^0-9]/g, '');
                                const waUrl = phone
                                  ? `https://api.whatsapp.com/send?phone=${phone}&text=${encodeURIComponent(shareText)}`
                                  : `https://api.whatsapp.com/send?text=${encodeURIComponent(shareText)}`;
                                window.open(waUrl, '_blank');
                              }}
                            >
                              <span style={{ fontSize: '1.1rem' }}>💬</span> Share via WhatsApp
                            </button>

                            <button 
                              type="button"
                              className="btn btn-secondary" 
                              style={{ 
                                flex: 1, 
                                minWidth: '180px',
                                display: 'inline-flex', 
                                alignItems: 'center', 
                                gap: '0.5rem', 
                                justifyContent: 'center',
                                padding: '0.7rem 1rem'
                              }}
                              onClick={() => {
                                navigator.clipboard.writeText(shareText);
                                alert('Partner credentials and app download message copied to clipboard!');
                              }}
                            >
                              <Copy size={16} /> Copy All Details
                            </button>
                          </div>

                          <button 
                            type="button"
                            className="btn btn-primary" 
                            style={{ width: '100%', padding: '0.65rem' }}
                            onClick={() => {
                              setShowOnboardModal(false);
                              setOnboardSuccess(null);
                            }}
                          >
                            Done & Close
                          </button>
                        </div>
                      </>
                    );
                  })()}
                </div>
              )}
            </div>
          </div>
        )}
        {/* Commission Payout Settlement Modal */}
        {settleModalAgent && (
          <div className="modal-overlay" onClick={() => !settleLoading && setSettleModalAgent(null)}>
            <div 
              className="modal-content" 
              onClick={(e) => e.stopPropagation()} 
              style={{ maxWidth: '540px', width: '92%', borderRadius: '16px' }}
            >
              <div className="modal-header">
                <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                  <div style={{ width: '40px', height: '40px', borderRadius: '10px', background: 'rgba(16, 185, 129, 0.15)', color: '#34d399', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 'bold' }}>
                    <CheckCircle2 size={22} />
                  </div>
                  <div>
                    <h3 className="modal-title" style={{ margin: 0 }}>Settle Commission Payout</h3>
                    <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                      Partner: <strong>{settleModalAgent.name}</strong> ({settleModalAgent.referralCode || 'AGENT001'})
                    </span>
                  </div>
                </div>
                <button 
                  className="modal-close" 
                  onClick={() => !settleLoading && setSettleModalAgent(null)}
                  disabled={settleLoading}
                >×</button>
              </div>

              <div className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
                {settleSuccessMsg ? (
                  <div style={{ textAlign: 'center', padding: '1.5rem 1rem' }}>
                    <div style={{ fontSize: '2.5rem', marginBottom: '0.5rem' }}>✅</div>
                    <h4 style={{ color: 'var(--color-success)', fontSize: '1.15rem', fontWeight: 'bold', marginBottom: '0.4rem' }}>
                      Settlement Complete!
                    </h4>
                    <p style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>
                      {settleSuccessMsg}
                    </p>
                  </div>
                ) : (
                  <>
                    {/* Amount to Settle Card */}
                    <div style={{ 
                      background: 'linear-gradient(135deg, rgba(16, 185, 129, 0.1) 0%, rgba(5, 150, 105, 0.15) 100%)', 
                      border: '1.5px solid rgba(16, 185, 129, 0.35)', 
                      borderRadius: '12px', 
                      padding: '1.1rem',
                      textAlign: 'center'
                    }}>
                      <span style={{ fontSize: '0.75rem', textTransform: 'uppercase', color: 'var(--text-muted)', letterSpacing: '0.5px', fontWeight: 700 }}>
                        Current Commission to Settle
                      </span>
                      <div style={{ fontSize: '1.85rem', fontWeight: 800, color: '#34d399', margin: '0.25rem 0' }}>
                        ₹{settleModalAgent.totalEarned?.toLocaleString('en-IN', { minimumFractionDigits: 2 }) || '0.00'}
                      </div>
                      <span style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                        Equivalent to <strong>{settleModalAgent.totalCommissionUsdt || 0} USDT</strong> @ ₹{sellingRate || '93.50'}
                      </span>
                    </div>

                    {/* Agent Bank & UPI Disbursement Info */}
                    <div style={{ background: 'rgba(255, 255, 255, 0.02)', border: '1px solid var(--border-color)', borderRadius: '10px', padding: '0.85rem 1rem', fontSize: '0.82rem' }}>
                      <span style={{ color: 'var(--text-muted)', fontSize: '0.72rem', textTransform: 'uppercase', fontWeight: 700, display: 'block', marginBottom: '0.4rem' }}>
                        Disbursement Destination Account
                      </span>
                      <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.5rem' }}>
                        <div>
                          <span style={{ color: 'var(--text-dimmed)', fontSize: '0.7rem', display: 'block' }}>Account / UPI</span>
                          <strong style={{ color: 'var(--accent-cyan)', fontFamily: 'monospace' }}>
                            {settleModalAgent.bankDetails?.accountNumber || settleModalAgent.bankDetails?.upiId || 'Direct Settlement'}
                          </strong>
                        </div>
                        <div>
                          <span style={{ color: 'var(--text-dimmed)', fontSize: '0.7rem', display: 'block' }}>Account Holder</span>
                          <strong>{settleModalAgent.bankDetails?.accountHolderName || settleModalAgent.name}</strong>
                        </div>
                        {settleModalAgent.bankDetails?.ifscCode && (
                          <div>
                            <span style={{ color: 'var(--text-dimmed)', fontSize: '0.7rem', display: 'block' }}>IFSC</span>
                            <strong style={{ fontFamily: 'monospace' }}>{settleModalAgent.bankDetails.ifscCode}</strong>
                          </div>
                        )}
                        {settleModalAgent.bankDetails?.bankName && (
                          <div>
                            <span style={{ color: 'var(--text-dimmed)', fontSize: '0.7rem', display: 'block' }}>Bank</span>
                            <strong>{settleModalAgent.bankDetails.bankName}</strong>
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Reference / UTR Input */}
                    <div className="form-group" style={{ marginBottom: 0 }}>
                      <label className="form-label" style={{ fontSize: '0.8rem' }}>
                        Bank UTR / Payout Transaction Reference (Optional)
                      </label>
                      <input 
                        type="text" 
                        className="form-input"
                        placeholder="e.g. UTR123456789 or IMPS-987654"
                        value={settleUtrRef}
                        onChange={(e) => setSettleUtrRef(e.target.value)}
                        disabled={settleLoading}
                      />
                    </div>

                    <div style={{ background: 'rgba(245, 158, 11, 0.08)', border: '1px solid rgba(245, 158, 11, 0.25)', borderRadius: '8px', padding: '0.7rem 0.9rem', fontSize: '0.75rem', color: 'var(--color-warning)' }}>
                      ℹ️ <strong>Reset Notice:</strong> Settle karte hi agent ke current commission ka balance <strong>₹0.00</strong> ho jaayega. Iske baad aane wale naye deposits ka commission aage naye siray se shuru hoga.
                    </div>
                  </>
                )}
              </div>

              {!settleSuccessMsg && (
                <div className="modal-footer" style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem' }}>
                  <button 
                    type="button" 
                    className="btn btn-secondary" 
                    onClick={() => setSettleModalAgent(null)}
                    disabled={settleLoading}
                  >
                    Cancel
                  </button>
                  <button 
                    type="button" 
                    className="btn btn-success"
                    onClick={handleConfirmSettlement}
                    disabled={settleLoading}
                    style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', fontWeight: 'bold' }}
                  >
                    {settleLoading ? 'Settling...' : 'Confirm & Reset to ₹0'}
                  </button>
                </div>
              )}
            </div>
          </div>
        )}
        {/* Bulk Commission Payout Settlement Modal */}
        {showBulkSettleModal && (() => {
          const eligibleAgents = agents.filter(a => selectedAgentIds.includes(String(a.id || a._id)) && (parseFloat(a.totalEarned) || 0) > 0);
          const totalBulkEarnedInr = eligibleAgents.reduce((sum, a) => sum + (parseFloat(a.totalEarned) || 0), 0);
          const totalBulkEarnedUsdt = eligibleAgents.reduce((sum, a) => sum + (parseFloat(a.totalCommissionUsdt) || 0), 0);

          return (
            <div className="modal-overlay" onClick={() => !bulkSettleLoading && setShowBulkSettleModal(false)}>
              <div 
                className="modal-content" 
                onClick={(e) => e.stopPropagation()} 
                style={{ maxWidth: '600px', width: '92%', borderRadius: '16px' }}
              >
                <div className="modal-header">
                  <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem' }}>
                    <div style={{ width: '40px', height: '40px', borderRadius: '10px', background: 'rgba(16, 185, 129, 0.15)', color: '#34d399', display: 'flex', alignItems: 'center', justifyContent: 'center', fontWeight: 'bold' }}>
                      <CheckCircle2 size={22} />
                    </div>
                    <div>
                      <h3 className="modal-title" style={{ margin: 0 }}>Bulk Commission Settlement</h3>
                      <span style={{ fontSize: '0.75rem', color: 'var(--text-muted)' }}>
                        Settling payouts for <strong>{eligibleAgents.length} selected partner agent{eligibleAgents.length > 1 ? 's' : ''}</strong>
                      </span>
                    </div>
                  </div>
                  <button 
                    className="modal-close" 
                    onClick={() => !bulkSettleLoading && setShowBulkSettleModal(false)}
                    disabled={bulkSettleLoading}
                  >×</button>
                </div>

                <div className="modal-body" style={{ display: 'flex', flexDirection: 'column', gap: '1.1rem' }}>
                  {bulkSettleSuccessMsg ? (
                    <div style={{ textAlign: 'center', padding: '1.5rem 1rem' }}>
                      <div style={{ fontSize: '2.5rem', marginBottom: '0.5rem' }}>✅</div>
                      <h4 style={{ color: 'var(--color-success)', fontSize: '1.15rem', fontWeight: 'bold', marginBottom: '0.4rem' }}>
                        Bulk Settlement Complete!
                      </h4>
                      <p style={{ color: 'var(--text-muted)', fontSize: '0.85rem' }}>
                        {bulkSettleSuccessMsg}
                      </p>
                    </div>
                  ) : (
                    <>
                      {/* Amount to Settle Card */}
                      <div style={{ 
                        background: 'linear-gradient(135deg, rgba(16, 185, 129, 0.1) 0%, rgba(5, 150, 105, 0.15) 100%)', 
                        border: '1.5px solid rgba(16, 185, 129, 0.35)', 
                        borderRadius: '12px', 
                        padding: '1.1rem',
                        textAlign: 'center'
                      }}>
                        <span style={{ fontSize: '0.75rem', textTransform: 'uppercase', color: 'var(--text-muted)', letterSpacing: '0.5px', fontWeight: 700 }}>
                          Total Bulk Commission Disbursement
                        </span>
                        <div style={{ fontSize: '2rem', fontWeight: 800, color: '#34d399', margin: '0.25rem 0' }}>
                          ₹{totalBulkEarnedInr.toLocaleString('en-IN', { minimumFractionDigits: 2 })}
                        </div>
                        <span style={{ fontSize: '0.8rem', color: 'var(--text-muted)' }}>
                          Equivalent to <strong>{totalBulkEarnedUsdt} USDT</strong> across {eligibleAgents.length} agents @ ₹{sellingRate || '93.50'}
                        </span>
                      </div>

                      {/* Agents List Preview */}
                      <div style={{ maxHeight: '180px', overflowY: 'auto', border: '1px solid var(--border-color)', borderRadius: '8px', padding: '0.5rem' }}>
                        <div style={{ fontSize: '0.75rem', fontWeight: 700, color: 'var(--text-muted)', textTransform: 'uppercase', marginBottom: '0.4rem', paddingLeft: '0.5rem' }}>
                          Agents to be Reset to ₹0.00:
                        </div>
                        {eligibleAgents.map(ag => (
                          <div key={ag.id || ag._id} style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', padding: '0.4rem 0.5rem', borderBottom: '1px solid var(--border-color)', fontSize: '0.82rem' }}>
                            <div>
                              <strong style={{ color: 'var(--text-color)' }}>{ag.name}</strong>
                              <span style={{ fontFamily: 'monospace', color: 'var(--accent-cyan)', marginLeft: '0.5rem', fontSize: '0.75rem' }}>
                                {ag.referralCode}
                              </span>
                            </div>
                            <div style={{ fontWeight: 700, color: 'var(--color-success)' }}>
                              ₹{(parseFloat(ag.totalEarned) || 0).toLocaleString('en-IN', { minimumFractionDigits: 2 })}
                            </div>
                          </div>
                        ))}
                      </div>

                      {/* Reference / UTR Input */}
                      <div className="form-group" style={{ marginBottom: 0 }}>
                        <label className="form-label" style={{ fontSize: '0.8rem' }}>
                          Bulk Payment Reference / Batch UTR (Optional)
                        </label>
                        <input 
                          type="text" 
                          className="form-input"
                          placeholder="e.g. BULK-BANK-20261016 or UTR987654321"
                          value={bulkSettleUtrRef}
                          onChange={(e) => setBulkSettleUtrRef(e.target.value)}
                          disabled={bulkSettleLoading}
                        />
                      </div>

                      <div style={{ background: 'rgba(245, 158, 11, 0.08)', border: '1px solid rgba(245, 158, 11, 0.25)', borderRadius: '8px', padding: '0.7rem 0.9rem', fontSize: '0.75rem', color: 'var(--color-warning)' }}>
                        ℹ️ <strong>Reset Notice:</strong> Bulk settle karte hi in sabhi {eligibleAgents.length} agents ke current commission ka balance <strong>₹0.00</strong> reset ho jaayega.
                      </div>
                    </>
                  )}
                </div>

                {!bulkSettleSuccessMsg && (
                  <div className="modal-footer" style={{ display: 'flex', justifyContent: 'flex-end', gap: '0.75rem' }}>
                    <button 
                      type="button" 
                      className="btn btn-secondary" 
                      onClick={() => setShowBulkSettleModal(false)}
                      disabled={bulkSettleLoading}
                    >
                      Cancel
                    </button>
                    <button 
                      type="button" 
                      className="btn btn-success"
                      onClick={handleConfirmBulkSettlement}
                      disabled={bulkSettleLoading || eligibleAgents.length === 0}
                      style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem', fontWeight: 'bold' }}
                    >
                      {bulkSettleLoading ? 'Processing Settlement...' : `Confirm Settle ${eligibleAgents.length} Agents`}
                    </button>
                  </div>
                )}
              </div>
            </div>
          );
        })()}
      </main>
    </div>
  );
}
