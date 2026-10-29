import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../shared/widgets/app_scaffold.dart';
import 'transactions_provider.dart';
import '../home/rate_provider.dart';
import '../auth/auth_provider.dart';
import '../profile/locale_provider.dart';

class TrackerScreen extends ConsumerStatefulWidget {
  final String depositId;

  const TrackerScreen({super.key, required this.depositId});

  @override
  ConsumerState<TrackerScreen> createState() => _TrackerScreenState();
}

class _TrackerScreenState extends ConsumerState<TrackerScreen> {
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    _startPolling();
  }

  void _startPolling() {
    // Poll the dashboard endpoint every 10 seconds while open
    _pollingTimer = Timer.periodic(const Duration(seconds: 10), (timer) async {
      await ref.read(transactionsNotifierProvider.notifier).fetchDashboard();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  String _formatIndianCurrency(double value) {
    final formatter = NumberFormat.currency(
      locale: 'en_IN',
      symbol: '₹',
      decimalDigits: 2,
    );
    return formatter.format(value);
  }

  Future<void> _launchTransactionChat(TransactionModel tx, {String? forcedChannel}) async {
    final settings = ref.read(settingsNotifierProvider);
    final authState = ref.read(authProvider);
    final sellerName = authState.user?.name ?? 'Merchant';
    final sellerPhone = authState.user?.phone ?? '';

    final messageText = "⚡ 777 GATEWAY TRANSACTION SUPPORT\n"
        "--------------------------------\n"
        "Seller: $sellerName${sellerPhone.isNotEmpty ? ' ($sellerPhone)' : ''}\n"
        "Deposit ID: ${tx.id}\n"
        "Amount: ${(tx.amountUsdt).toStringAsFixed(2)} USDT\n"
        "Network: ${tx.network}\n"
        "TXID Hash: ${tx.txHash}\n"
        "Status: ${tx.status.toUpperCase()}\n"
        "--------------------------------\n"
        "Please assist with my payout / confirmation.";

    final channel = forcedChannel ?? settings.hawalaChannel;
    final encoded = Uri.encodeComponent(messageText);

    if (channel == 'whatsapp') {
      var phone = settings.hawalaWhatsappNumber.replaceAll(RegExp(r'[^0-9]'), '');
      if (phone.isEmpty) phone = '919876543210';
      final nativeUrl = Uri.parse('whatsapp://send?phone=$phone&text=$encoded');
      final webUrl = Uri.parse('https://wa.me/$phone?text=$encoded');
      try {
        final launched = await launchUrl(nativeUrl, mode: LaunchMode.externalNonBrowserApplication);
        if (!launched) await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } catch (_) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } else {
      var handle = settings.hawalaTelegramHandle.trim();
      if (handle.startsWith('https://t.me/')) handle = handle.replaceFirst('https://t.me/', '');
      if (handle.startsWith('@')) handle = handle.substring(1);
      if (handle.isEmpty) handle = 'G_777_hawala_desk';

      final nativeUrl = Uri.parse('tg://resolve?domain=$handle&text=$encoded');
      final webUrl = Uri.parse('https://t.me/$handle?text=$encoded');
      try {
        final launched = await launchUrl(nativeUrl, mode: LaunchMode.externalNonBrowserApplication);
        if (!launched) await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      } catch (_) {
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _copyToClipboard(BuildContext context, String text, String label, bool isHindi) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF138808),
        duration: const Duration(seconds: 2),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(
              isHindi ? '$label कॉपी हो गया' : '$label copied to clipboard',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txState = ref.watch(transactionsNotifierProvider);
    final locale = ref.watch(localeProvider);
    final isHindi = locale.languageCode == 'hi';

    // Find the active transaction matching depositId
    final TransactionModel activeTx = txState.transactions.firstWhere(
      (tx) => tx.id == widget.depositId,
      orElse: () => txState.transactions.isNotEmpty
          ? txState.transactions.first
          : TransactionModel(
              id: widget.depositId,
              userId: '',
              txHash: '',
              amountUsdt: 0.0,
              network: 'TRC20',
              rateLockedInr: 0,
              status: 'pending',
              createdAt: DateTime.now().toIso8601String(),
            ),
    );

    final lockedRate = activeTx.rateLockedInr > 0
        ? activeTx.rateLockedInr
        : (ref.watch(settingsNotifierProvider).exchangeRate > 0
            ? ref.watch(settingsNotifierProvider).exchangeRate
            : 92.50);

    final expectedPayout = activeTx.amountUsdt * lockedRate;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgClr = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF8F9FA);
    final cardClr = isDark ? const Color(0xFF1E293B) : Colors.white;
    final borderClr = isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0);
    final textPrim = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B);
    final textSec = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final activeGreen = const Color(0xFF00E676);
    final activeRed = const Color(0xFFFF5252);
    final isPaid = activeTx.status == 'paid' || activeTx.payout?.status == 'paid';
    final isApproved = activeTx.status == 'approved' || isPaid;
    final isRejected = activeTx.status == 'rejected';

    return AppScaffold(
      backgroundColor: bgClr,
      appBar: AppBar(
        title: Text(isHindi ? 'लेन-देन रसीद' : 'Transaction Receipt'),
        backgroundColor: bgClr,
        iconTheme: IconThemeData(color: textPrim),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(transactionsNotifierProvider.notifier).fetchDashboard();
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 8),

              // ==============================================================
              // ⭐ CELEBRATORY CHECKMARK / STATUS HEADER ⭐
              // ==============================================================
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isRejected ? activeRed : activeGreen).withValues(alpha: 0.15),
                  border: Border.all(color: isRejected ? activeRed : activeGreen, width: 2.5),
                  boxShadow: [
                    BoxShadow(
                      color: (isRejected ? activeRed : activeGreen).withValues(alpha: 0.25),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  isRejected
                      ? Icons.cancel_rounded
                      : Icons.check_rounded,
                  color: isRejected ? activeRed : activeGreen,
                  size: 48,
                ),
              ),
              const SizedBox(height: 16),

              Text(
                isRejected
                    ? (isHindi ? 'डिपॉजिट अस्वीकृत (Rejected)' : 'Deposit Rejected')
                    : (isApproved
                        ? (isHindi ? 'डिपॉजिट स्वीकृत (Approved)!' : 'Deposit Approved!')
                        : (isHindi ? 'डिपॉजिट सबमिट हो गया!' : 'Deposit Submitted!')),
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: isRejected ? activeRed : textPrim,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 4),

              Text(
                isRejected
                    ? (isHindi
                        ? 'यह लेन-देन एडमिन द्वारा अस्वीकृत कर दिया गया है'
                        : 'This transaction was rejected by admin')
                    : (isApproved
                        ? (isHindi
                            ? 'आपका लेन-देन स्वीकृत हो गया है और भुगतान प्रक्रिया में है'
                            : 'Your deposit was approved and payout is being processed')
                        : (isHindi
                            ? 'आपका लेन-देन सफलतापूर्वक दर्ज कर लिया गया है'
                            : 'Your transaction has been recorded successfully')),
                style: TextStyle(fontSize: 13, color: textSec),
              ),
              const SizedBox(height: 24),

              // ==============================================================
              // ⭐ EXPECTED INR PAYOUT CARD ⭐
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: cardClr,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderClr),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      isHindi ? 'अपेक्षित INR भुगतान' : 'Expected INR Payout',
                      style: TextStyle(
                        color: textSec,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _formatIndianCurrency(expectedPayout),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: activeGreen,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? activeGreen.withValues(alpha: 0.15)
                            : Colors.amber.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isPaid
                              ? activeGreen.withValues(alpha: 0.4)
                              : Colors.amber.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPaid ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                            size: 13,
                            color: isPaid ? activeGreen : Colors.amber,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isPaid
                                ? (isHindi ? 'भुगतान पूर्ण' : 'PAID')
                                : (isHindi ? 'समीक्षा में' : 'UNDER REVIEW'),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: isPaid ? activeGreen : Colors.amber,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),

                    Divider(height: 32, color: borderClr),

                    // Amount Sold
                    _buildReceiptRow(
                      label: isHindi ? 'बिक्री राशि (Amount Sold)' : 'Amount Sold',
                      value: '${activeTx.amountUsdt.toStringAsFixed(2)} USDT',
                      subtitle: 'Network: ${activeTx.network}',
                      textPrim: textPrim,
                      textSec: textSec,
                    ),
                    const SizedBox(height: 12),

                    // Locked Rate
                    _buildReceiptRow(
                      label: isHindi ? 'लॉक की गई दर (Locked Rate)' : 'Locked Rate',
                      value: '₹${lockedRate.toStringAsFixed(2)} / USDT',
                      textPrim: textPrim,
                      textSec: textSec,
                    ),
                    const SizedBox(height: 12),

                    // Transaction Hash (TXID)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isHindi ? 'लेन-देन हैश (TXID)' : 'Transaction (TXID)',
                          style: TextStyle(color: textSec, fontSize: 13),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: InkWell(
                            onTap: () => _copyToClipboard(
                              context,
                              activeTx.txHash,
                              'TXID Hash',
                              isHindi,
                            ),
                            borderRadius: BorderRadius.circular(8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Flexible(
                                  child: Text(
                                    activeTx.txHash.isNotEmpty ? activeTx.txHash : '—',
                                    textAlign: TextAlign.end,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      fontFamily: 'monospace',
                                      color: Color(0xFF64B5F6),
                                    ),
                                  ),
                                ),
                                if (activeTx.txHash.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  const Icon(Icons.copy_rounded, size: 14, color: Color(0xFF64B5F6)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ==============================================================
              // ⭐ DYNAMIC STATUS TICK / ALERT BANNER ⭐
              // ==============================================================
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isRejected
                      ? (isDark ? const Color(0xFF281114) : const Color(0xFFFFEBEE))
                      : (isDark ? const Color(0xFF0F2318) : const Color(0xFFE8F5E9)),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isRejected
                        ? activeRed.withValues(alpha: 0.4)
                        : const Color(0xFF138808).withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: isRejected ? activeRed : const Color(0xFF138808),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isRejected ? Icons.cancel_rounded : Icons.check_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isRejected
                                ? (isHindi
                                    ? 'लेन-देन एडमिन द्वारा अस्वीकृत कर दिया गया है'
                                    : 'Transaction rejected by admin')
                                : (isApproved
                                    ? (isHindi
                                        ? 'डिपॉजिट स्वीकृत! भुगतान प्रक्रिया में है।'
                                        : 'Deposit approved! Payout in progress.')
                                    : (isHindi
                                        ? 'लेन-देन समीक्षा में है। कृपया थोड़ी देर प्रतीक्षा करें।'
                                        : 'Transaction is under review. Please wait for a while.')),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: isRejected
                                  ? (isDark ? const Color(0xFFFF5252) : const Color(0xFFC62828))
                                  : (isDark ? const Color(0xFF00E676) : const Color(0xFF1B5E20)),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isRejected
                                ? (isHindi
                                    ? 'कृपया अपने TXID और नेटवर्क विवरण की जाँच करें या अधिक सहायता के लिए सपोर्ट से संपर्क करें।'
                                    : 'Please check your TXID and network details or contact customer support for assistance.')
                                : (isApproved
                                    ? (isHindi
                                        ? 'आपका INR भुगतान आपके पंजीकृत बैंक/UPI खाते में भेजा जा रहा है।'
                                        : 'Your INR payout is being transferred to your registered bank / UPI account.')
                                    : (isHindi
                                        ? 'ब्लॉकचेन पर पुष्टि होते ही INR भुगतान आपके पंजीकृत खाते में स्थानांतरित कर दिया जाएगा।'
                                        : 'Once verified on the blockchain, your INR payout will be credited directly to your registered payout account.')),
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? Colors.white70 : Colors.black87,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ==============================================================
              // ⭐ DIRECT BACK TO HOME ACTION BUTTONS ⭐
              // ==============================================================
              SizedBox(
                width: double.infinity,
                height: 52,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9933), Color(0xFF138808)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF138808).withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => context.go('/home'),
                      borderRadius: BorderRadius.circular(14),
                      splashColor: Colors.white.withValues(alpha: 0.25),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.home_rounded, color: Colors.white, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              isHindi ? 'होम पर वापस जाएं' : 'BACK TO HOME',
                              style: const TextStyle(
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
              ),
              const SizedBox(height: 12),

              // View In History secondary button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/history'),
                  icon: const Icon(Icons.receipt_long_rounded, size: 18),
                  label: Text(
                    isHindi ? 'लेन-देन इतिहास देखें' : 'View in History',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: textPrim,
                    side: BorderSide(color: borderClr),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // ==============================================================
              // ⭐ QUICK SUPPORT LINK ⭐
              // ==============================================================
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _launchTransactionChat(activeTx),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.support_agent_rounded, size: 18, color: Color(0xFF00E676)),
                        const SizedBox(width: 8),
                        Text(
                          isHindi
                              ? 'मदद चाहिए? सहायता से संपर्क करें'
                              : 'Need assistance? Chat with Support',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: activeGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptRow({
    required String label,
    required String value,
    String? subtitle,
    required Color textPrim,
    required Color textSec,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: textSec, fontSize: 13)),
        const SizedBox(width: 14),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              value,
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: textPrim),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: textSec),
              ),
            ],
          ],
        ),
      ],
    );
  }
}
