import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/services/notification_service.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../transactions/transactions_provider.dart';
import 'notifications_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _hasPermission = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _checkAndRequestPermission();
      if (mounted) {
        ref.read(notificationsNotifierProvider.notifier).fetchNotifications();
        ref.read(transactionsNotifierProvider.notifier).fetchDashboard();
      }
    });
  }

  Future<void> _checkAndRequestPermission() async {
    final status = await Permission.notification.status;
    if (mounted) {
      setState(() {
        _hasPermission = status.isGranted;
      });
    }
    if (!status.isGranted) {
      final granted = await NotificationService.instance.requestPermission();
      if (mounted) {
        setState(() {
          _hasPermission = granted;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final list = ref.watch(notificationsNotifierProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgClr = isDark ? const Color(0xFF0B0F19) : const Color(0xFFF4F6F9);
    final cardClr = isDark ? const Color(0xFF161F30) : Colors.white;
    final textPrim = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final textSec = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
    final borderClr = isDark ? const Color(0xFF24324D) : const Color(0xFFE2E8F0);

    final greenClr = isDark ? const Color(0xFF00E676) : const Color(0xFF10B981);
    final redClr = isDark ? const Color(0xFFFF5252) : const Color(0xFFEF4444);
    final blueClr = isDark ? const Color(0xFF40C4FF) : const Color(0xFF3B82F6);

    final unreadCount = list.where((item) => !item.isRead).length;

    return AppScaffold(
      backgroundColor: bgClr,
      appBar: AppBar(
        title: Row(
          children: [
            const Text(
              'Notifications',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: redClr,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$unreadCount NEW',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ],
        ),
        backgroundColor: bgClr,
        iconTheme: IconThemeData(color: textPrim),
        elevation: 0,
        actions: [
          if (unreadCount > 0)
            TextButton.icon(
              icon: Icon(Icons.done_all_rounded, size: 16, color: greenClr),
              label: Text(
                'Mark all read',
                style: TextStyle(
                  color: greenClr,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              onPressed: () => ref
                  .read(notificationsNotifierProvider.notifier)
                  .markAllAsRead(),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: greenClr,
        onRefresh: () async {
          await ref
              .read(notificationsNotifierProvider.notifier)
              .fetchNotifications();
          await ref
              .read(transactionsNotifierProvider.notifier)
              .fetchDashboard();
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          children: [
            // Prominent Permission Banner if notifications are disabled
            if (!_hasPermission)
              Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B).withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.notifications_active_rounded,
                        color: Color(0xFFF59E0B),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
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
                          const SizedBox(height: 3),
                          Text(
                            'Allow notifications to receive instant sound & vibration alerts when your deposits are approved or rejected.',
                            style: TextStyle(
                              fontSize: 11,
                              color: textPrim.withValues(alpha: 0.8),
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () async {
                        final granted = await NotificationService.instance
                            .requestPermission();
                        if (!granted) {
                          await openAppSettings();
                        }
                        if (mounted) {
                          final status = await Permission.notification.status;
                          setState(() {
                            _hasPermission = status.isGranted;
                          });
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFF59E0B),
                        foregroundColor: Colors.black,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: const Text(
                        'ALLOW',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Empty State
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFE2E8F0),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_none_rounded,
                        size: 42,
                        color: textSec.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'No Notifications Yet',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: textPrim,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'अभी कोई सूचना नहीं है',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: greenClr,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'When your USDT deposits are approved or rejected by admin, updates will appear here in real time.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        color: textSec,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 24),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await ref
                            .read(notificationsNotifierProvider.notifier)
                            .fetchNotifications();
                        await ref
                            .read(transactionsNotifierProvider.notifier)
                            .fetchDashboard();
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Refresh Feed'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: greenClr,
                        side: BorderSide(color: greenClr),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              // Notification Cards
              ...list.map((item) {
                final isApproved = item.type == 'approved';
                final isRejected = item.type == 'rejected';
                final isVerified = item.type == 'verified';

                final Color statusColor = isApproved
                    ? greenClr
                    : (isRejected ? redClr : (isVerified ? blueClr : textSec));

                final Color statusBg = statusColor.withValues(
                  alpha: isDark ? 0.12 : 0.08,
                );

                final date =
                    DateTime.tryParse(item.timestamp)?.toLocal() ??
                    DateTime.now();
                final timeFormatted =
                    DateFormat('dd MMM, hh:mm a').format(date);

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: cardClr,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: !item.isRead
                          ? statusColor.withValues(alpha: 0.6)
                          : borderClr,
                      width: !item.isRead ? 1.5 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: !item.isRead
                            ? statusColor.withValues(alpha: 0.1)
                            : Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: !item.isRead ? 12 : 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        ref
                            .read(notificationsNotifierProvider.notifier)
                            .markAsRead(item.id);
                        context.push('/history');
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Top Bar: Badge, Unread Dot, Timestamp
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: statusColor.withValues(alpha: 0.3),
                                      width: 1,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isApproved
                                            ? Icons.check_circle_rounded
                                            : (isRejected
                                                ? Icons.cancel_rounded
                                                : Icons.verified_rounded),
                                        size: 13,
                                        color: statusColor,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        isApproved
                                            ? 'APPROVED'
                                            : (isRejected
                                                ? 'REJECTED'
                                                : 'VERIFIED'),
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                if (!item.isRead) ...[
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                ],
                                Text(
                                  timeFormatted,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: textSec,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),

                            // Notification Title
                            Text(
                              item.title,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: textPrim,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Body Description
                            Text(
                              item.body,
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark
                                    ? Colors.white70
                                    : const Color(0xFF475569),
                                height: 1.4,
                              ),
                            ),

                            // Details Row
                            if (item.amountUsdt != null || item.utr != null) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  if (item.amountUsdt != null)
                                    _buildInfoPill(
                                      icon: Icons.currency_bitcoin_rounded,
                                      label:
                                          '${item.amountUsdt!.toStringAsFixed(item.amountUsdt!.truncateToDouble() == item.amountUsdt! ? 0 : 2)} USDT (${item.network ?? "TRC20"})',
                                      isDark: isDark,
                                      color: statusColor,
                                    ),
                                  if (isApproved && item.payoutInr != null)
                                    _buildInfoPill(
                                      icon: Icons.payments_rounded,
                                      label: NumberFormat.currency(
                                        locale: 'en_IN',
                                        symbol: '₹',
                                        decimalDigits: 2,
                                      ).format(item.payoutInr),
                                      isDark: isDark,
                                      color: greenClr,
                                    ),
                                  if (item.utr != null &&
                                      item.utr!.trim().isNotEmpty)
                                    InkWell(
                                      onTap: () {
                                        Clipboard.setData(
                                          ClipboardData(text: item.utr!),
                                        );
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'UTR Reference copied to clipboard',
                                            ),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                      },
                                      borderRadius: BorderRadius.circular(6),
                                      child: _buildInfoPill(
                                        icon: Icons.copy_rounded,
                                        label: 'UTR: ${item.utr!}',
                                        isDark: isDark,
                                        color: const Color(0xFF64B5F6),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoPill({
    required IconData icon,
    required String label,
    required bool isDark,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: color.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white70 : const Color(0xFF334155),
            ),
          ),
        ],
      ),
    );
  }
}
