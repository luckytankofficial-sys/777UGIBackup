import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/notification_service.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../auth/auth_provider.dart';
import '../bank_details/bank_provider.dart';
import '../notifications/notifications_provider.dart';
import '../transactions/transactions_provider.dart';
import 'rate_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  bool _hasNotificationPermission = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      await _requestPermissionOnStart();
      if (mounted) {
        ref.read(transactionsNotifierProvider.notifier).fetchDashboard(silent: true);
        ref.read(notificationsNotifierProvider.notifier).fetchNotifications();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final granted = await NotificationService.instance.isPermissionGranted();
    if (mounted) {
      setState(() {
        _hasNotificationPermission = granted;
      });
    }
  }

  Future<void> _requestPermissionOnStart() async {
    final granted = await NotificationService.instance.isPermissionGranted();
    if (!granted) {
      final reqGranted = await NotificationService.instance.requestPermission();
      if (mounted) {
        setState(() {
          _hasNotificationPermission = reqGranted;
        });
      }
    }
  }

  String _formatIndianCurrency(double value) {
    return NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    ).format(value);
  }

  Widget _buildNotificationPermissionBanner(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF59E0B).withValues(alpha: isDark ? 0.15 : 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF59E0B).withValues(alpha: 0.6),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications_active_rounded,
              color: Color(0xFFF59E0B),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enable Notifications (सूचनाएं चालू करें)',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                    color: Color(0xFFF59E0B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Get instant alerts when your USDT deposits are approved or rejected.',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () async {
              final granted = await NotificationService.instance.requestPermission();
              if (!granted) {
                await openAppSettings();
              }
              await _checkPermission();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: Colors.black,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'ENABLE',
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 11,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = ref.watch(authProvider).user;
    final bankState = ref.watch(bankDetailsNotifierProvider);
    final txState = ref.watch(transactionsNotifierProvider);

    final isBankComplete = bankState.accountNumber.trim().isNotEmpty ||
        bankState.upiId.trim().isNotEmpty;

    return AppScaffold(
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(settingsNotifierProvider.notifier).fetchSettings();
          await ref.read(transactionsNotifierProvider.notifier).fetchDashboard();
          await ref.read(notificationsNotifierProvider.notifier).fetchNotifications();
          await ref.read(bankDetailsNotifierProvider.notifier).fetchBankDetails();
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: 120.0,
              floating: true,
              pinned: true,
              stretch: true,
              backgroundColor: theme.scaffoldBackgroundColor,
              elevation: 0,
              scrolledUnderElevation: 2,
              flexibleSpace: FlexibleSpaceBar(
                expandedTitleScale: 1.2,
                titlePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                title: Text(
                  'Hello, ${user?.name ?? "Merchant"} 👋',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                background: Container(color: theme.scaffoldBackgroundColor),
              ),
              actions: [
                Builder(
                  builder: (context) {
                    final notifications = ref.watch(notificationsNotifierProvider);
                    final unreadCount = notifications.where((n) => !n.isRead).length;
                    return IconButton(
                      icon: unreadCount > 0
                          ? Badge(
                              backgroundColor: colorScheme.error,
                              label: Text('$unreadCount'),
                              child: const Icon(Icons.notifications_none_rounded),
                            )
                          : const Icon(Icons.notifications_none_rounded),
                      onPressed: () => context.push('/notifications'),
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.account_circle_outlined),
                  onPressed: () => context.push('/profile'),
                ),
                const SizedBox(width: 8),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (!_hasNotificationPermission)
                    _buildNotificationPermissionBanner(context),
                  _buildAvailableBalanceCard(context, ref),
                  const SizedBox(height: 24),
                  _buildLiveRateSection(context, ref),
                  const SizedBox(height: 24),
                  _buildQuickAction(context, ref, isBankComplete),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Performance Overview', style: theme.textTheme.titleMedium),
                      TextButton(
                        onPressed: () => context.push('/history'),
                        child: const Text('View All'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildStatsGrid(context, txState),
                  const SizedBox(height: 32),
                  Text('Getting Started', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  _buildConfigChecklist(context, isBankComplete),
                  const SizedBox(height: 40),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableBalanceCard(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final rateSettings = ref.watch(settingsNotifierProvider);
    final txState = ref.watch(transactionsNotifierProvider);

    final approvedTxs = txState.transactions.where(
      (t) => t.status == 'approved' || t.status == 'confirmed' || t.status == 'verified',
    ).toList();

    final liveRate = rateSettings.exchangeRate > 0 ? rateSettings.exchangeRate : 93.50;
    final availableInrBalance = approvedTxs.fold<double>(
      0.0,
      (sum, t) => sum + (t.amountUsdt * (t.rateLockedInr > 0 ? t.rateLockedInr : liveRate)),
    );

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.primary.withBlue(150)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Available Payout',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _formatIndianCurrency(availableInrBalance),
            style: theme.textTheme.headlineLarge?.copyWith(
              color: Colors.white,
              fontSize: 36,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white70, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Based on ${approvedTxs.length} approved trades',
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveRateSection(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final rateSettings = ref.watch(settingsNotifierProvider);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.trending_up_rounded, color: theme.colorScheme.primary),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Current Buy Rate', style: theme.textTheme.bodyMedium),
                  Text(
                    '${_formatIndianCurrency(rateSettings.exchangeRate)} / USDT',
                    style: theme.textTheme.titleLarge,
                  ),
                ],
              ),
            ),
            const Icon(Icons.sync_rounded, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, WidgetRef ref, bool isBankComplete) {
    if (!isBankComplete) {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Colors.orange.shade900.withValues(alpha: 0.28),
              Colors.amber.shade900.withValues(alpha: 0.16),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.orange.shade600.withValues(alpha: 0.6),
            width: 1.5,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _showBankRequiredDialog(context),
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade800.withValues(alpha: 0.35),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.lock_rounded, color: Colors.orange.shade400, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'SELL USDT (LOCKED)',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          letterSpacing: 0.8,
                          color: Colors.orangeAccent,
                        ),
                      ),
                      Text(
                        'Setup bank details to unlock instant selling',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // ==============================================================
    // ⭐ UNLOCKED: TRICOLOR (SAFFRON & GREEN) GRADIENT BUTTON ⭐
    // ==============================================================
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF9933), Color(0xFF138808)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF138808).withValues(alpha: 0.45),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: const Color(0xFFFF9933).withValues(alpha: 0.30),
            blurRadius: 12,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showPayoutModeBottomSheet(context, ref),
          borderRadius: BorderRadius.circular(16),
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.currency_exchange_rounded, color: Colors.white, size: 22),
                SizedBox(width: 12),
                Text(
                  'SELL USDT NOW',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.1,
                    fontSize: 15,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPayoutModeBottomSheet(BuildContext parentContext, WidgetRef ref) {
    final rateSettings = ref.read(settingsNotifierProvider);
    final hawalaMin = rateSettings.hawalaMinLimit > 0 ? rateSettings.hawalaMinLimit : 2000.0;
    final rate = rateSettings.exchangeRate > 0 ? rateSettings.exchangeRate : 92.5;

    final amountController = TextEditingController(text: '200');
    String selectedMode = 'BANK'; // 'BANK', 'UPI', 'HAWALA'

    showModalBottomSheet(
      context: parentContext,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetCtx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final theme = Theme.of(context);
            final enteredAmount = double.tryParse(amountController.text.trim()) ?? 0.0;
            final isHawalaEligible = enteredAmount >= hawalaMin;
            final inrEquivalent = enteredAmount * rate;

            return Container(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 24,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF9933), Color(0xFF138808)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.payments_rounded, color: Colors.white, size: 22),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Payout Mode',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                'Choose how you wish to receive INR payouts',
                                style: TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Amount input & Live Rate conversion
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Quantity to Sell',
                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
                              ),
                              Text(
                                'Rate: ${_formatIndianCurrency(rate)} / USDT',
                                style: const TextStyle(fontSize: 12, color: Colors.greenAccent, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: amountController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlignVertical: TextAlignVertical.center,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              letterSpacing: 0.5,
                              height: 1.25,
                            ),
                            decoration: InputDecoration(
                              isDense: false,
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.05),
                              hintText: 'Enter USDT',
                              hintStyle: TextStyle(
                                color: Colors.white.withValues(alpha: 0.3),
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                              suffixText: 'USDT',
                              suffixStyle: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFF00E676),
                                height: 1.25,
                              ),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  width: 1,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.12),
                                  width: 1,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: Color(0xFF00E676),
                                  width: 1.8,
                                ),
                              ),
                            ),
                            onChanged: (val) {
                              setModalState(() {
                                // If Hawala was selected and new amount falls below minimum, reset to BANK
                                if (selectedMode == 'HAWALA' && !isHawalaEligible) {
                                  selectedMode = 'BANK';
                                }
                              });
                            },
                          ),
                          const Divider(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Estimated INR Payout:', style: TextStyle(fontSize: 12, color: Colors.grey)),
                              Text(
                                _formatIndianCurrency(inrEquivalent),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),
                    // Quick Quantity Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _buildQuickAmountChip('200', amountController, setModalState),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip('500', amountController, setModalState),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip('1000', amountController, setModalState),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip(hawalaMin.toInt().toString(), amountController, setModalState, label: '${hawalaMin.toInt()} (Hawala Min)'),
                          const SizedBox(width: 8),
                          _buildQuickAmountChip('5000', amountController, setModalState),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
                    const Text(
                      'AVAILABLE PAYMENT MODES',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Option 1: Bank Transfer (IMPS / NEFT)
                    _buildModeTile(
                      title: 'Bank Transfer (IMPS / NEFT)',
                      subtitle: 'Direct deposit into your verified bank account',
                      badge: 'Standard',
                      badgeColor: Colors.blueAccent,
                      icon: Icons.account_balance_rounded,
                      isSelected: selectedMode == 'BANK',
                      isEnabled: true,
                      onTap: () => setModalState(() => selectedMode = 'BANK'),
                    ),

                    const SizedBox(height: 10),

                    // Option 2: UPI Instant
                    _buildModeTile(
                      title: 'UPI Instant Transfer',
                      subtitle: 'Immediate automated credit to registered UPI ID',
                      badge: 'Instant',
                      badgeColor: Colors.purpleAccent,
                      icon: Icons.bolt_rounded,
                      isSelected: selectedMode == 'UPI',
                      isEnabled: true,
                      onTap: () => setModalState(() => selectedMode = 'UPI'),
                    ),

                    const SizedBox(height: 10),

                    // Option 3: Hawala / Cash Pickup with Admin Minimum Rule
                    _buildModeTile(
                      title: 'Hawala Cash Pickup',
                      subtitle: isHawalaEligible
                          ? 'Hawala is Allowed (Minimum ${hawalaMin.toInt()} USDT)'
                          : 'Hawala is Allowed for ${hawalaMin.toInt()}+ USDT orders.',
                      badge: isHawalaEligible
                          ? 'Min: ${hawalaMin.toInt()} USDT'
                          : 'Min: ${hawalaMin.toInt()} USDT',
                      badgeColor: isHawalaEligible ? Colors.green : Colors.amber.shade700,
                      icon: isHawalaEligible ? Icons.handshake_rounded : Icons.lock_outline_rounded,
                      isSelected: selectedMode == 'HAWALA',
                      isEnabled: isHawalaEligible,
                      onTap: () {
                        if (!isHawalaEligible) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: Colors.red.shade900,
                              duration: const Duration(seconds: 3),
                              content: Row(
                                children: [
                                  const Icon(Icons.lock_rounded, color: Colors.white, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Hawala is Allowed for minimum ${hawalaMin.toInt()} USDT set by Admin. Current quantity is ${enteredAmount.toInt()} USDT.',
                                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                          return;
                        }
                        setModalState(() => selectedMode = 'HAWALA');
                      },
                    ),

                    const SizedBox(height: 24),

                    // Tricolor Confirm Button
                    Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF9933), Color(0xFF138808)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF138808).withValues(alpha: 0.45),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: () {
                            if (enteredAmount < 200) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: Colors.red,
                                  content: Text('Minimum trade quantity is 200 USDT.'),
                                ),
                              );
                              return;
                            }
                            if (selectedMode == 'HAWALA' && !isHawalaEligible) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: Colors.red.shade900,
                                  content: Text('Hawala orders require minimum ${hawalaMin.toInt()} USDT set by Admin.'),
                                ),
                              );
                              return;
                            }
                            Navigator.pop(bottomSheetCtx);
                            parentContext.push('/deposit?mode=$selectedMode&amount=${amountController.text.trim()}');
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 18),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                                SizedBox(width: 10),
                                Text(
                                  'CONTINUE TO SELL USDT',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.1,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildQuickAmountChip(
    String amount,
    TextEditingController controller,
    StateSetter setModalState, {
    String? label,
  }) {
    final isSelected = controller.text.trim() == amount;
    return Material(
      color: isSelected ? const Color(0xFF138808).withValues(alpha: 0.25) : Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () {
          controller.text = amount;
          controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length),
          );
          setModalState(() {});
        },
        borderRadius: BorderRadius.circular(10),
        splashColor: const Color(0xFF138808).withValues(alpha: 0.3),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? const Color(0xFF138808) : Colors.white.withValues(alpha: 0.12),
            ),
          ),
          child: Text(
            label ?? '$amount USDT',
            style: TextStyle(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              color: isSelected ? Colors.greenAccent : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeTile({
    required String title,
    required String subtitle,
    required String badge,
    required Color badgeColor,
    required IconData icon,
    required bool isSelected,
    required bool isEnabled,
    required VoidCallback onTap,
  }) {
    final bgColor = isEnabled
        ? (isSelected ? const Color(0xFF138808).withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.03))
        : Colors.red.shade900.withValues(alpha: 0.08);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: isEnabled ? const Color(0xFF138808).withValues(alpha: 0.25) : Colors.red.withValues(alpha: 0.2),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isEnabled
                  ? (isSelected ? const Color(0xFF138808) : Colors.white.withValues(alpha: 0.1))
                  : Colors.red.shade800.withValues(alpha: 0.35),
              width: isSelected ? 2 : 1,
            ),
          ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isEnabled
                    ? (isSelected ? const Color(0xFF138808).withValues(alpha: 0.2) : Colors.white.withValues(alpha: 0.06))
                    : Colors.red.shade900.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isEnabled
                    ? (isSelected ? const Color(0xFF138808) : Colors.white70)
                    : Colors.redAccent,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: isEnabled ? Colors.white : Colors.white54,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: badgeColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: isEnabled ? Colors.grey : Colors.red.shade300,
                    ),
                  ),
                ],
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: Color(0xFF138808), size: 20)
            else if (!isEnabled)
              const Icon(Icons.lock_rounded, color: Colors.redAccent, size: 18),
          ],
        ),
      ),
    ),
  );
}

  Widget _buildStatsGrid(BuildContext context, TransactionsState txState) {
    final txs = txState.transactions;

    // Completed / approved transactions
    final completedTxs = txs.where((tx) {
      final st = tx.status.toLowerCase().trim();
      final pst = (tx.payout?.status ?? '').toLowerCase().trim();
      return st == 'approved' ||
          st == 'paid' ||
          st == 'completed' ||
          st == 'verified' ||
          st == 'confirmed' ||
          pst == 'approved' ||
          pst == 'paid' ||
          pst == 'completed';
    }).toList();

    // Active transactions (pending verification or in processing)
    final activeTxs = txs.where((tx) {
      final st = tx.status.toLowerCase().trim();
      return st == 'pending' ||
          st == 'review' ||
          st == 'processing' ||
          st == 'submitted';
    }).toList();

    final double totalUsdt = completedTxs.fold<double>(
      0.0,
      (sum, tx) => sum + tx.amountUsdt,
    );

    final double totalInr = completedTxs.fold<double>(
      0.0,
      (sum, tx) {
        final payoutAmount = tx.payout?.amountInr;
        if (payoutAmount != null && payoutAmount > 0) {
          return sum + payoutAmount;
        }
        final rate = tx.rateLockedInr > 0 ? tx.rateLockedInr : 90.0;
        return sum + (tx.amountUsdt * rate);
      },
    );

    final completedCount = completedTxs.length;
    final rejectedCount = txs
        .where((tx) => tx.status.toLowerCase().trim() == 'rejected')
        .length;
    final activeCount = activeTxs.isNotEmpty
        ? activeTxs.length
        : (txs.length - completedCount - rejectedCount).clamp(0, 9999);

    final displayUsdt = totalUsdt > 0 ? totalUsdt : txState.totalUsdtSold;
    final displayInr = totalInr > 0 ? totalInr : txState.totalInrReceived;

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.4,
      children: [
        _buildStatCard(
          context,
          'Total Sold',
          '${displayUsdt.toStringAsFixed(displayUsdt.truncateToDouble() == displayUsdt ? 0 : 2)} USDT',
          Icons.account_balance_wallet_outlined,
        ),
        _buildStatCard(
          context,
          'Total Earned',
          _formatIndianCurrency(displayInr),
          Icons.payments_outlined,
        ),
        _buildStatCard(
          context,
          'Completed',
          completedCount.toString(),
          Icons.check_circle_outline_rounded,
        ),
        _buildStatCard(
          context,
          'Active Trades',
          activeCount.toString(),
          Icons.hourglass_empty_rounded,
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigChecklist(BuildContext context, bool isBankComplete) {
    return Card(
      child: Column(
        children: [
          _buildChecklistItem(
            context,
            title: 'Bank Details',
            subtitle: isBankComplete ? 'Configured successfully' : 'Not setup yet',
            isComplete: isBankComplete,
            onTap: () => context.push('/bank-details'),
          ),
          const Divider(indent: 60),
          _buildChecklistItem(
            context,
            title: 'Account Verification',
            subtitle: 'Identity verified',
            isComplete: true,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  Widget _buildChecklistItem(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool isComplete,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: isComplete ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(
          isComplete ? Icons.check_rounded : Icons.priority_high_rounded,
          color: isComplete ? Colors.green : Colors.orange,
          size: 20,
        ),
      ),
      title: Text(title, style: theme.textTheme.titleSmall),
      subtitle: Text(subtitle, style: theme.textTheme.bodySmall),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
    );
  }

  void _showBankRequiredDialog(BuildContext parentContext) {
    showDialog(
      context: parentContext,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(Icons.lock_rounded, color: Colors.orange.shade700, size: 24),
            const SizedBox(width: 10),
            const Text(
              'Setup Bank Account First',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        content: const Text(
          'Please configure your payout Bank Account or UPI ID to unlock USDT selling and receive instant INR payouts.',
          style: TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Later'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              if (parentContext.mounted) {
                parentContext.push('/bank-details');
              }
            },
            child: const Text('Configure Bank Now'),
          ),
        ],
      ),
    );
  }
}
