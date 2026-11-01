import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";
import "../../core/theme/theme.dart";
import "notifications_provider.dart";

class PartnerNotificationsScreen extends ConsumerStatefulWidget {
  const PartnerNotificationsScreen({super.key});

  @override
  ConsumerState<PartnerNotificationsScreen> createState() => _PartnerNotificationsScreenState();
}

class _PartnerNotificationsScreenState extends ConsumerState<PartnerNotificationsScreen> {
  String _selectedFilter = "all";

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(partnerNotificationsProvider.notifier).markAllAsRead();
      }
    });
  }

  String _formatTime(String ts) {
    try {
      final dt = DateTime.parse(ts).toLocal();
      final now = DateTime.now();
      if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
        return "Today, ${DateFormat('hh:mm a').format(dt)}";
      }
      return DateFormat("dd MMM, hh:mm a").format(dt);
    } catch (_) {
      return "Recent";
    }
  }

  IconData _getIcon(String type) {
    switch (type) {
      case "signup":
        return Icons.person_add_alt_1_rounded;
      case "deposit_created":
        return Icons.bolt_rounded;
      case "deposit_approved":
        return Icons.check_circle_rounded;
      case "deposit_rejected":
        return Icons.cancel_rounded;
      case "payout_settled":
        return Icons.account_balance_wallet_rounded;
      case "commission_changed":
        return Icons.trending_up_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  Color _getColor(String type) {
    switch (type) {
      case "signup":
        return AppTheme.primaryColor;
      case "deposit_created":
        return AppTheme.warningOrange;
      case "deposit_approved":
        return AppTheme.primaryColor;
      case "deposit_rejected":
        return AppTheme.dangerRed;
      case "payout_settled":
        return AppTheme.goldAccent;
      case "commission_changed":
        return AppTheme.appleBlue;
      default:
        return AppTheme.primaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(partnerNotificationsProvider);
    final notifier = ref.read(partnerNotificationsProvider.notifier);

    final filtered = notifications.where((n) {
      if (_selectedFilter == "all") return true;
      if (_selectedFilter == "merchants") return n.type == "signup";
      if (_selectedFilter == "deposits") return n.type.contains("deposit");
      if (_selectedFilter == "settlements") return n.type == "payout_settled";
      if (_selectedFilter == "commission") return n.type == "commission_changed";
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.bgCanvas,
      appBar: AppBar(
        title: const Text(
          "Notifications & Alerts",
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          if (notifications.any((n) => !n.isRead))
            TextButton.icon(
              onPressed: () => notifier.markAllAsRead(),
              icon: const Icon(Icons.done_all_rounded, size: 16, color: AppTheme.mintGreen),
              label: const Text(
                "Mark Read",
                style: TextStyle(color: AppTheme.mintGreen, fontWeight: FontWeight.bold, fontSize: 12),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                _buildFilterChip("all", "All Alerts", notifications.length),
                const SizedBox(width: 8),
                _buildFilterChip("merchants", "Merchants", notifications.where((n) => n.type == "signup").length),
                const SizedBox(width: 8),
                _buildFilterChip("deposits", "Deposits", notifications.where((n) => n.type.contains("deposit")).length),
                const SizedBox(width: 8),
                _buildFilterChip("settlements", "Payouts", notifications.where((n) => n.type == "payout_settled").length),
                const SizedBox(width: 8),
                _buildFilterChip("commission", "Commission", notifications.where((n) => n.type == "commission_changed").length),
              ],
            ),
          ),
          const Divider(color: AppTheme.borderSubtle, height: 1),

          // List
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none_rounded,
                          size: 56,
                          color: AppTheme.textMuted.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "No notifications yet",
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            "You will receive real-time alerts for new merchant signups, USDT deposits, admin approvals, weekly settlements, and commission updates.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: AppTheme.textMuted, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: filtered.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final item = filtered[i];
                      final icon = _getIcon(item.type);
                      final color = _getColor(item.type);

                      return InkWell(
                        onTap: () {
                          if (!item.isRead) {
                            notifier.markAsRead(item.id);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: item.isRead
                                ? AppTheme.cardSurface
                                : AppTheme.cardSurface.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: item.isRead
                                  ? AppTheme.darkBorderColor
                                  : color.withValues(alpha: 0.5),
                              width: item.isRead ? 1 : 1.5,
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(icon, color: color, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.title,
                                            style: TextStyle(
                                              fontWeight: item.isRead ? FontWeight.bold : FontWeight.w900,
                                              fontSize: 13.5,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ),
                                        if (!item.isRead)
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              color: color,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.body,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: AppTheme.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      _formatTime(item.timestamp),
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: AppTheme.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String key, String label, int count) {
    final isSelected = _selectedFilter == key;
    return ChoiceChip(
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = key),
      label: Text(
        "$label ($count)",
        style: TextStyle(
          fontSize: 11,
          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          color: isSelected ? Colors.white : AppTheme.textMuted,
        ),
      ),
      backgroundColor: AppTheme.cardSurface,
      selectedColor: AppTheme.primaryColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      side: BorderSide(
        color: isSelected ? AppTheme.primaryColor : AppTheme.darkBorderColor,
      ),
      showCheckmark: false,
    );
  }
}

