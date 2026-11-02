import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../core/models/network_model.dart';
import '../core/models/audit_record.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../services/auth_service.dart';
import '../services/audit_history_service.dart';
import '../services/blockchain_service.dart';
import '../services/wallet_sync_service.dart';
import '../widgets/crypto_logo.dart';
import 'audit_history_screen.dart';
import 'login_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _txHashController = TextEditingController();

  int _currentTabIndex = 0;
  bool _isLoading = false;
  bool _isSyncing = false;
  String? _errorMessage;

  String _partnerName = 'Partner';
  Map<String, String> _partnerProfile = {};

  VerificationResult? _txResult;
  Map<String, String> _adminWallets = {};
  Timer? _realtimeSyncTimer;
  bool _isWalletsExpanded = false;

  @override
  void initState() {
    super.initState();
    _loadPartnerProfile();
    _loadAndSyncWallets();
    _startRealtimeSync();
    WalletSyncService.walletsNotifier.addListener(_onWalletsUpdated);
  }

  void _onWalletsUpdated() {
    if (mounted) {
      setState(() {
        _adminWallets = WalletSyncService.currentWallets;
      });
    }
  }

  void _startRealtimeSync() {
    _realtimeSyncTimer?.cancel();
    // Real-time automatic background polling every 15 seconds
    _realtimeSyncTimer = Timer.periodic(const Duration(seconds: 15), (_) async {
      await WalletSyncService.syncFromBackend();
    });
  }

  Future<void> _loadPartnerProfile() async {
    final profile = await AuthService.syncCurrentPartnerProfile();
    await AuditHistoryService.getHistory();
    if (mounted) {
      setState(() {
        _partnerProfile = profile;
        _partnerName = profile['name']?.isNotEmpty == true ? profile['name']! : 'Partner';
      });
    }
  }

  Future<void> _loadAndSyncWallets() async {
    setState(() => _isSyncing = true);
    final wallets = await WalletSyncService.init();
    if (mounted) {
      setState(() {
        _adminWallets = wallets;
        _isSyncing = false;
      });
    }
  }

  Future<void> _manualSync() async {
    setState(() => _isSyncing = true);
    final ok = await WalletSyncService.syncFromBackend();
    if (mounted) {
      setState(() {
        _adminWallets = WalletSyncService.currentWallets;
        _isSyncing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? 'Admin wallets synchronized with database (${WalletSyncService.activeWalletCount} active)'
                : 'Using cached admin wallets (${WalletSyncService.activeWalletCount} active)',
          ),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    _realtimeSyncTimer?.cancel();
    WalletSyncService.walletsNotifier.removeListener(_onWalletsUpdated);
    _txHashController.dispose();
    super.dispose();
  }

  void _verifyTransaction() async {
    final hash = _txHashController.text.trim();
    if (hash.isEmpty) {
      setState(() => _errorMessage = 'Please enter a transaction hash');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _txResult = null;
    });

    try {
      // Real-time JIT sync: fetch latest addresses directly from DB at microsecond of audit
      await WalletSyncService.syncFromBackend();
      _adminWallets = WalletSyncService.currentWallets;

      final res = await BlockchainService.verify(
        txHash: hash,
        userWallets: _adminWallets,
      );
      setState(() {
        _txResult = res;
        _isLoading = false;
      });

      // Auto-save to Audit History
      try {
        final expectedWallet = _getExpectedAdminWallet(res.networkId);
        final isDestinationOurs = _isDestinationOurWallet(res);
        final isGenuineUsdt = res.symbol == 'USDT' && res.isContractWhitelisted == true && res.contractAddress != 'NATIVE';
        final networkObj = _getNetworkForResult(res);

        final record = AuditRecord(
          id: '${DateTime.now().millisecondsSinceEpoch}_${hash.hashCode.abs()}',
          txHash: hash,
          networkId: res.networkId ?? 'bsc',
          networkName: networkObj?.name ?? (res.networkId ?? 'Blockchain').toUpperCase(),
          amount: res.amount,
          currency: res.symbol,
          isOriginal: isGenuineUsdt,
          tokenContract: res.contractAddress ?? '',
          receivedInAdminWallet: isDestinationOurs,
          senderAddress: res.from,
          recipientAddress: res.to,
          adminWalletConfig: expectedWallet,
          blockHeight: res.blockNumber > 0 ? '#${res.blockNumber}' : 'Confirmed',
          networkFee: res.fee,
          timestamp: DateTime.now(),
          status: res.status.name.toUpperCase(),
          auditedBy: _partnerName,
          agentCode: _partnerProfile['agentCode'] ?? _partnerProfile['referralCode'] ?? '',
          agentEmail: _partnerProfile['email'] ?? '',
          agentPhone: _partnerProfile['phone'] ?? '',
        );

        await AuditHistoryService.saveAudit(record);
      } catch (e) {
        debugPrint('[HomeScreen] Failed to auto-save audit record: $e');
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  void _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.darkSurfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppTheme.darkBorderColor),
        ),
        title: Row(
          children: [
            const Icon(Icons.logout_rounded, color: AppTheme.error, size: 22),
            const SizedBox(width: 10),
            Text(
              'Exit Partner Session?',
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.darkTextPrimary,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to log out of 777 Crypto Auditor?',
          style: GoogleFonts.plusJakartaSans(
            color: AppTheme.darkTextSecondary,
            fontSize: 13,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.darkTextSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await AuthService.logout();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false,
        );
      }
    }
  }

  Network? _getNetworkForResult(VerificationResult res) {
    if (res.networkId != null) {
      try {
        return supportedNetworks.firstWhere((n) => n.id == res.networkId);
      } catch (_) {}
    }
    return null;
  }

  String _getExpectedAdminWallet(String? networkId) {
    return WalletSyncService.getWalletForNetwork(networkId);
  }

  bool _isDestinationOurWallet(VerificationResult res) {
    if (res.type == TransactionType.received) return true;
    final expected = _getExpectedAdminWallet(res.networkId).trim().toLowerCase();
    if (expected.isEmpty) return false;
    return res.to.trim().toLowerCase() == expected;
  }

  String _formatAddress(String addr) {
    if (addr.length <= 16) return addr;
    return '${addr.substring(0, 8)}...${addr.substring(addr.length - 8)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.darkBackgroundColor,
      appBar: _buildAppBar(),
      body: IndexedStack(
        index: _currentTabIndex,
        sizing: StackFit.expand,
        children: [
          SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Signature Hero Banner
                _buildHeroCard(),
                const SizedBox(height: 16),

                // 2. Official Admin Deposit Wallets (Live Database Synced)
                _buildOfficialAdminWalletsCard(),
                const SizedBox(height: 16),

                // 3. Transaction Hash Input Card
                _buildInputCard(),
                const SizedBox(height: 16),

                // 3. Error Banner (if any)
                if (_errorMessage != null) ...[
                  _buildErrorBanner(_errorMessage!),
                  const SizedBox(height: 16),
                ],

                // 4. Audit Result Section (Original vs Fake & Wallet Destination)
                if (_txResult != null) _buildAuditResultCard(_txResult!),

                const SizedBox(height: 40),
              ],
            ),
          ),
          const AuditHistoryScreen(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppTheme.darkSurfaceColor,
          border: Border(
            top: BorderSide(color: AppTheme.darkBorderColor, width: 1),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentTabIndex,
          onTap: (index) => setState(() => _currentTabIndex = index),
          backgroundColor: Colors.transparent,
          elevation: 0,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: AppTheme.darkTextMuted,
          selectedLabelStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700,
            fontSize: 11,
          ),
          unselectedLabelStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.verified_user_outlined),
              activeIcon: Icon(Icons.verified_user_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.history_rounded),
              activeIcon: Icon(Icons.manage_history_rounded),
              label: 'Audit History',
            ),
          ],
        ),
      ),
    );
  }

  // --- APP BAR ---
  PreferredSizeWidget _buildAppBar() {
    final activeWallets = WalletSyncService.activeWalletCount;

    return AppBar(
      backgroundColor: AppTheme.darkBackgroundColor,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleSpacing: 18,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '777 Crypto Auditor',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkTextPrimary,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: _isSyncing ? AppTheme.warning : AppTheme.primaryColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _isSyncing
                    ? 'Syncing Admin Wallets...'
                    : '$_partnerName • $activeWallets Admin Wallets',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: _isSyncing ? AppTheme.warning : AppTheme.primaryLight,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        // Theme Toggle Button (Dark / Light Theme)
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppTheme.darkSurfaceColor,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.darkBorderColor),
            ),
            child: Icon(
              ThemeController.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              color: ThemeController.isDark ? Colors.amber : AppTheme.primaryColor,
              size: 17,
            ),
          ),
          onPressed: () {
            setState(() {
              ThemeController.toggleTheme();
            });
          },
          tooltip: ThemeController.isDark ? 'Switch to Light Theme' : 'Switch to Dark Theme',
        ),
        IconButton(
          icon: _isSyncing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
                )
              : const Icon(Icons.sync_rounded, color: AppTheme.primaryColor, size: 22),
          onPressed: _isSyncing ? null : _manualSync,
          tooltip: 'Sync Admin Wallets with Database',
        ),
        IconButton(
          icon: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: AppTheme.darkSurfaceColor,
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.darkBorderColor),
            ),
            child: const Icon(Icons.power_settings_new_rounded, color: AppTheme.error, size: 16),
          ),
          onPressed: _logout,
          tooltip: 'Logout',
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // --- 1. HERO SECURITY BANNER ---
  Widget _buildHeroCard() {
    return Container(
      decoration: AppTheme.heroCardDecoration(),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.verified_user_rounded, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '777 ANTI-FRAUD PROTOCOL',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'ON-CHAIN AUDIT',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Blockchain Transaction Verifier',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter transaction hash to verify if the token is Original USDT (Official Contract) and verify if the deposit arrived in your merchant wallet.',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.white.withValues(alpha: 0.9),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // --- OFFICIAL ADMIN WALLETS COLUMN ---
  Widget _buildOfficialAdminWalletsCard() {
    return Container(
      decoration: AppTheme.cardDecoration(),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _isWalletsExpanded = !_isWalletsExpanded),
            borderRadius: BorderRadius.circular(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.account_balance_wallet_rounded, color: AppTheme.primaryColor, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Official Admin Wallets',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.darkTextPrimary,
                          ),
                        ),
                        Text(
                          'Live Synced with DB • 4 Chains',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppTheme.primaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppTheme.darkSurfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.darkBorderColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isWalletsExpanded ? 'Hide' : 'View',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: AppTheme.primaryLight,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(
                        _isWalletsExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                        color: AppTheme.primaryLight,
                        size: 16,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_isWalletsExpanded) ...[
            const SizedBox(height: 14),
            _buildAdminWalletRow('BSC (BEP-20 USDT)', _adminWallets['BEP20'] ?? '', 'BNB'),
            const SizedBox(height: 8),
            _buildAdminWalletRow('Ethereum (ERC-20 USDT)', _adminWallets['ERC20'] ?? '', 'ETH'),
            const SizedBox(height: 8),
            _buildAdminWalletRow('Tron (TRC-20 USDT)', _adminWallets['TRC20'] ?? '', 'TRX'),
            const SizedBox(height: 8),
            _buildAdminWalletRow('Solana (SPL USDT)', _adminWallets['SOL'] ?? '', 'SOL'),
          ],
        ],
      ),
    );
  }

  Widget _buildAdminWalletRow(String networkLabel, String address, String cryptoSymbol) {
    final cleanAddr = address.trim();
    final short = cleanAddr.length > 20
        ? '${cleanAddr.substring(0, 10)}...${cleanAddr.substring(cleanAddr.length - 8)}'
        : cleanAddr;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.darkBorderColor),
      ),
      child: Row(
        children: [
          CryptoLogo(symbol: cryptoSymbol, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  networkLabel,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkTextMuted,
                  ),
                ),
                Text(
                  cleanAddr.isEmpty ? 'Not Configured in Database' : short,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cleanAddr.isEmpty ? AppTheme.darkTextMuted : AppTheme.darkTextPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (cleanAddr.isNotEmpty)
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: cleanAddr));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Copied $networkLabel Admin Wallet: $cleanAddr'),
                    backgroundColor: AppTheme.primaryColor,
                    duration: const Duration(seconds: 2),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.copy_rounded, size: 15, color: AppTheme.primaryColor),
              ),
            ),
        ],
      ),
    );
  }

  // --- 2. TRANSACTION HASH INPUT CARD ---
  Widget _buildInputCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: AppTheme.cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Enter Transaction Hash',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkTextPrimary,
                ),
              ),
              InkWell(
                onTap: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (data?.text != null) {
                    _txHashController.text = data!.text!.trim();
                    setState(() {});
                  }
                },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.paste_rounded, color: AppTheme.primaryColor, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Paste',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Tx Input Field
          TextField(
            controller: _txHashController,
            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppTheme.darkTextPrimary),
            decoration: InputDecoration(
              hintText: 'Paste 0x... (EVM), Tron 64-hex, or Solana signature',
              prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.primaryColor, size: 22),
              suffixIcon: _txHashController.text.isNotEmpty
                  ? IconButton(
                      icon: Icon(Icons.clear_rounded, size: 18, color: AppTheme.darkTextSecondary),
                      onPressed: () => setState(() => _txHashController.clear()),
                    )
                  : null,
            ),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _verifyTransaction(),
          ),
          const SizedBox(height: 18),

          // Run Audit Button (Solid Emerald)
          ElevatedButton(
            onPressed: _isLoading ? null : _verifyTransaction,
            child: _isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 20, color: Colors.white),
                      SizedBox(width: 8),
                      Text('RUN BLOCKCHAIN AUDIT'),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  // --- 3. ERROR BANNER ---
  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppTheme.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.error.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppTheme.error, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.plusJakartaSans(
                color: AppTheme.error,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- 4. AUDIT RESULT CARD (ORIGINAL/FAKE + OUR WALLET STATUS) ---
  Widget _buildAuditResultCard(VerificationResult res) {
    final network = _getNetworkForResult(res);
    final isFake = res.contractWarning != null;
    final isGenuineUsdt = res.symbol == 'USDT' && res.isContractWhitelisted == true && res.contractAddress != 'NATIVE';
    final isReceivedInWallet = _isDestinationOurWallet(res);
    final expectedWallet = _getExpectedAdminWallet(res.networkId);

    Color cardBorder;
    if (isFake) {
      cardBorder = AppTheme.error;
    } else if (isGenuineUsdt) {
      cardBorder = AppTheme.primaryColor.withValues(alpha: 0.6);
    } else {
      cardBorder = AppTheme.warning.withValues(alpha: 0.6);
    }

    return Container(
      decoration: AppTheme.cardDecoration(
        borderColor: cardBorder,
      ),
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row with Chain Name & Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CryptoLogo(symbol: network?.nativeCurrency.symbol ?? res.symbol, size: 26),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Audit Result',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkTextPrimary,
                        ),
                      ),
                      Text(
                        network?.name ?? 'Blockchain Ledger',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.darkTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (res.status == TransactionStatus.valid ? AppTheme.primaryColor : AppTheme.error)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: (res.status == TransactionStatus.valid ? AppTheme.primaryColor : AppTheme.error)
                        .withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  res.status == TransactionStatus.valid ? 'CONFIRMED ON CHAIN' : 'FAILED ON CHAIN',
                  style: GoogleFonts.plusJakartaSans(
                    color: res.status == TransactionStatus.valid ? AppTheme.primaryColor : AppTheme.error,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // ==========================================
          // NOTICE 1: TOKEN AUTHENTICITY (ORIGINAL vs FAKE/FLASH vs NATIVE)
          // ==========================================
          _buildTokenAuthenticityBanner(res, network),
          const SizedBox(height: 12),

          // ==========================================
          // NOTICE 2: WALLET DESTINATION (OUR WALLET vs NOT OUR WALLET)
          // ==========================================
          _buildWalletDestinationBanner(res, isReceivedInWallet, expectedWallet),
          const SizedBox(height: 18),

          // Amount Transferred Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.darkSurfaceElevated,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.darkBorderColor),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AMOUNT TRANSFERRED',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.darkTextMuted,
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Flexible(
                            child: Text(
                              res.amount,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                color: isFake ? AppTheme.error : Colors.white,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            res.symbol,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: isFake ? AppTheme.error : AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                      if (res.symbol == 'USDT' && !isFake) ...[
                        const SizedBox(height: 2),
                        Text(
                          '≈ \$${res.amount} USD',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            color: AppTheme.primaryLight,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                CryptoLogo(symbol: res.symbol, size: 48),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // From (Sender) Address Tile
          _buildAddressTile('From (Sender)', res.from, false),
          const SizedBox(height: 10),

          // To (Recipient) Address Tile - Highlighted if it's our wallet
          _buildAddressTile('To (Recipient)', res.to, isReceivedInWallet),
          const SizedBox(height: 16),

          // Block Number & Fee Row
          Row(
            children: [
              Expanded(
                child: _buildMetaTile(
                  icon: Icons.view_in_ar_rounded,
                  title: 'Block Height',
                  value: res.blockNumber > 0 ? '#${res.blockNumber}' : 'N/A',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildMetaTile(
                  icon: Icons.local_gas_station_rounded,
                  title: 'Network Fee',
                  value: '${res.fee} ${network?.nativeCurrency.symbol ?? ""}',
                ),
              ),
            ],
          ),

          // Synced Admin Wallet Reference Note (Subtle footer)
          if (expectedWallet.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.darkSurfaceElevated,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppTheme.darkBorderColor),
              ),
              child: Row(
                children: [
                  Icon(Icons.sync_rounded, size: 14, color: AppTheme.darkTextMuted),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Admin Wallet Config: ${_formatAddress(expectedWallet)}',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.darkTextSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // --- NOTICE 1: TOKEN AUTHENTICITY BANNER ---
  Widget _buildTokenAuthenticityBanner(VerificationResult res, Network? network) {
    final isFake = res.contractWarning != null;
    final isGenuineUsdt = res.symbol == 'USDT' && res.isContractWhitelisted == true && res.contractAddress != 'NATIVE';
    final isNative = res.contractAddress == 'NATIVE';

    if (isFake) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.error.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.error, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.error.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.warning_amber_rounded, color: AppTheme.error, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CRITICAL FRAUD: FAKE / FLASH USDT! ❌',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.error,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'This token is NOT from the official Tether contract on ${network?.name ?? 'blockchain'}. It is a fake/flash clone with 0 real value and cannot be redeemed for INR.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.darkTextPrimary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (isGenuineUsdt) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.verified_rounded, color: AppTheme.primaryColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ORIGINAL USDT (100% GENUINE) ✅',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Verified on-chain via official Tether treasury contract on ${network?.name ?? 'blockchain'}. Real asset with verified market liquidity.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.darkTextPrimary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Native token or other non-USDT transfer
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.warning.withValues(alpha: 0.5), width: 1.2),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.info_outline_rounded, color: AppTheme.warning, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isNative ? 'NATIVE ${res.symbol} TRANSFER (NOT USDT) ⚠️' : 'NON-USDT TOKEN TRANSFER (${res.symbol}) ⚠️',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.warning,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isNative
                      ? 'This transaction is a native ${res.symbol} transfer on ${network?.name ?? 'network'}. It is NOT a Tether USD (USDT) token deposit.'
                      : 'This transaction transferred ${res.symbol} from contract (${res.contractAddress ?? 'N/A'}), which is NOT the official Tether USDT contract.',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.darkTextPrimary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- NOTICE 2: WALLET DESTINATION BANNER ---
  Widget _buildWalletDestinationBanner(
    VerificationResult res,
    bool isReceivedInWallet,
    String expectedWallet,
  ) {
    if (isReceivedInWallet) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryColor, width: 1.5),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.account_balance_wallet_rounded, color: AppTheme.primaryColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'RECEIVED IN YOUR WALLET ✅',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tokens have arrived directly in your registered admin deposit wallet.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.darkTextPrimary,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (res.type == TransactionType.sent) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF3B82F6).withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF3B82F6), width: 1.2),
        ),
        child: Row(
          children: [
            const Icon(Icons.arrow_upward_rounded, color: Color(0xFF3B82F6), size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'SENT OUT FROM YOUR WALLET 📤',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF3B82F6),
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Unmatched: Not received in your wallet!
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.warning.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.warning, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.warning.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.cancel_outlined, color: AppTheme.warning, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NOT RECEIVED IN YOUR WALLET ⚠️',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.warning,
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'This transaction was sent to an external address (${_formatAddress(res.to)}), NOT your registered admin deposit wallet.',
                  style: GoogleFonts.plusJakartaSans(
                    color: AppTheme.darkTextPrimary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- ADDRESS TILE ---
  Widget _buildAddressTile(String label, String address, bool isHighlight) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isHighlight
            ? AppTheme.primaryColor.withValues(alpha: 0.08)
            : AppTheme.darkSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlight ? AppTheme.primaryColor.withValues(alpha: 0.5) : AppTheme.darkBorderColor,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: isHighlight ? AppTheme.primaryColor : AppTheme.darkTextMuted,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (isHighlight) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'YOUR WALLET',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  address.isEmpty ? 'N/A' : address,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: isHighlight ? AppTheme.primaryColor : AppTheme.darkTextPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (address.isNotEmpty)
            IconButton(
              icon: Icon(
                Icons.copy_rounded,
                size: 16,
                color: isHighlight ? AppTheme.primaryColor : AppTheme.darkTextSecondary,
              ),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: address));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Copied: $address'),
                    backgroundColor: AppTheme.primaryColor,
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  // --- META TILE ---
  Widget _buildMetaTile({required IconData icon, required String title, required String value}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.darkBorderColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppTheme.darkTextMuted, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.darkTextPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
