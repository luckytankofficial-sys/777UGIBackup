import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:intl/intl.dart";
import "../../core/theme/theme.dart";
import "../../core/widgets/live_refresh_button.dart";
import "../dashboard/partner_providers.dart";

enum TxStatus { approved, pending, rejected }

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  String _statusFilter = "all";
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.black, size: 18),
            const SizedBox(width: 8),
            Text(
              "$label copied to clipboard!",
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: AppTheme.mintGreen,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  TxStatus _classifyStatus(String raw) {
    final s = raw.toLowerCase().trim();
    if (s == 'approved' || s == 'paid' || s == 'completed' || s == 'verified' || s == 'confirmed') {
      return TxStatus.approved;
    }
    if (s == 'rejected' || s == 'cancelled' || s == 'declined' || s == 'failed') {
      return TxStatus.rejected;
    }
    return TxStatus.pending;
  }

  Color _getStatusColor(TxStatus status) {
    switch (status) {
      case TxStatus.approved:
        return AppTheme.mintGreen; // Green
      case TxStatus.pending:
        return AppTheme.warningOrange; // Yellow
      case TxStatus.rejected:
        return AppTheme.dangerRed; // Red
    }
  }

  String _getStatusLabel(TxStatus status) {
    switch (status) {
      case TxStatus.approved:
        return "APPROVED";
      case TxStatus.pending:
        return "PENDING APPROVAL";
      case TxStatus.rejected:
        return "REJECTED";
    }
  }

  IconData _getStatusIcon(TxStatus status) {
    switch (status) {
      case TxStatus.approved:
        return Icons.check_circle_rounded;
      case TxStatus.pending:
        return Icons.hourglass_top_rounded;
      case TxStatus.rejected:
        return Icons.cancel_rounded;
    }
  }

  String _formatDate(dynamic dateVal) {
    if (dateVal == null) return "N/A";
    try {
      final DateTime dt = DateTime.parse(dateVal.toString()).toLocal();
      return DateFormat("dd MMM yyyy, hh:mm a").format(dt);
    } catch (_) {
      return dateVal.toString();
    }
  }

  void _showTransactionDetailsModal(BuildContext context, Map<String, dynamic> tx, double sellingRate) {
    final userObj = (tx["userId"] is Map) ? Map<String, dynamic>.from(tx["userId"] as Map) : null;
    final String merchantName = tx["userName"]?.toString() ??
        userObj?["name"]?.toString() ??
        tx["merchantName"]?.toString() ??
        "Merchant Seller";
    final String merchantEmail = tx["userEmail"]?.toString() ??
        userObj?["email"]?.toString() ??
        tx["merchantEmail"]?.toString() ??
        "";
    final String merchantPhone = tx["userPhone"]?.toString() ??
        userObj?["phone"]?.toString() ??
        "";
    final String merchantId = tx["userId"] is String
        ? tx["userId"].toString()
        : (userObj?["id"]?.toString() ?? tx["id"]?.toString() ?? "");

    final String rawStatus = tx["status"]?.toString() ?? "pending";
    final TxStatus status = _classifyStatus(rawStatus);
    final Color statusColor = _getStatusColor(status);
    final String statusLabel = _getStatusLabel(status);
    final IconData statusIcon = _getStatusIcon(status);

    final num amountUsdt = (tx["amountUsdt"] as num?) ?? (tx["amount_usdt"] as num?) ?? 0;
    final num rateLockedInr = (tx["rateLockedInr"] as num?) ?? (tx["rate_locked_inr"] as num?) ?? sellingRate;
    final double totalTradeInr = (amountUsdt * rateLockedInr).toDouble();

    final num commUsdt = (tx["commissionAmount"] as num?) ?? (tx["commission_amount"] as num?) ?? 0;
    final double commInr = commUsdt * sellingRate;

    final String network = (tx["network"]?.toString() ?? "TRC20").toUpperCase();
    final String txHash = tx["txHash"]?.toString() ?? tx["tx_hash"]?.toString() ?? "";
    final String txId = tx["id"]?.toString() ?? "";
    final String formattedDate = _formatDate(tx["createdAt"] ?? tx["created_at"]);

    final payout = (tx["payout"] is Map) ? Map<String, dynamic>.from(tx["payout"] as Map) : null;
    final String payoutRef = payout?["payoutReference"]?.toString() ?? "";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF0F172A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: Color(0xFF334155), width: 1.5)),
          ),
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 12,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Handle Pill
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
                const SizedBox(height: 16),

                // Header Row with Title and Close
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Transaction Details",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: AppTheme.textMuted),
                      onPressed: () => Navigator.pop(ctx),
                      splashRadius: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // 1. Status Banner (Red / Yellow / Green)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: statusColor.withValues(alpha: 0.5), width: 1.5),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(statusIcon, color: statusColor, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusLabel,
                              style: TextStyle(
                                color: statusColor,
                                fontWeight: FontWeight.w900,
                                fontSize: 16,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              status == TxStatus.approved
                                  ? "Trade completed • Partner commission credited"
                                  : status == TxStatus.pending
                                      ? "Trade under admin verification"
                                      : "Trade rejected • Invalid or cancelled on gateway",
                              style: TextStyle(
                                color: statusColor.withValues(alpha: 0.9),
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 2. Section: Merchant Information ("merchant कौन है")
                _buildSectionHeader(Icons.person_rounded, "Merchant Information"),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppTheme.mintGreen.withValues(alpha: 0.15),
                        child: Text(
                          merchantName.isNotEmpty ? merchantName[0].toUpperCase() : "M",
                          style: const TextStyle(
                            color: AppTheme.mintGreen,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              merchantName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            if (merchantEmail.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                merchantEmail,
                                style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12.5),
                              ),
                            ],
                            if (merchantPhone.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                "Phone: $merchantPhone",
                                style: const TextStyle(color: AppTheme.textMuted, fontSize: 11.5),
                              ),
                            ],
                            if (merchantId.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                "Merchant ID: $merchantId",
                                style: const TextStyle(color: AppTheme.textMuted, fontSize: 10.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 3. Section: Trade & Deposit Breakdown ("क्या है", "कितना डाला")
                _buildSectionHeader(Icons.account_balance_wallet_rounded, "Deposit & Financial Breakdown"),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow("USDT Deposited", "${amountUsdt.toStringAsFixed(2)} USDT", highlightValue: true),
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow("Exchange Rate", "₹${rateLockedInr.toStringAsFixed(2)} / USDT"),
                      const Divider(color: Colors.white10, height: 18),
                      _buildDetailRow("Total INR Value", "₹${totalTradeInr.toStringAsFixed(2)}"),
                      const Divider(color: Colors.white10, height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Network Chain",
                            style: TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.cardElevated,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: AppTheme.mintGreen.withValues(alpha: 0.4)),
                            ),
                            child: Text(
                              network,
                              style: const TextStyle(
                                color: AppTheme.mintGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: Colors.white10, height: 18),
                      // Partner Commission Box
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.mintGreen.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppTheme.mintGreen.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Your Partner Commission",
                                  style: TextStyle(color: AppTheme.mintGreen, fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  "Credited to Partner balance",
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 10.5),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "+${commUsdt.toStringAsFixed(2)} USDT",
                                  style: const TextStyle(
                                    color: AppTheme.mintGreen,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                Text(
                                  "≈ ₹${commInr.toStringAsFixed(2)}",
                                  style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 4. Section: Blockchain Transaction Hash ("transaction hash है")
                _buildSectionHeader(Icons.tag_rounded, "Blockchain Hash"),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(
                        txHash.isNotEmpty ? txHash : "No transaction hash recorded for this entry.",
                        style: TextStyle(
                          fontFamily: "monospace",
                          fontSize: 12,
                          color: txHash.isNotEmpty ? const Color(0xFF67E8F9) : AppTheme.textMuted,
                          height: 1.4,
                        ),
                      ),
                      if (txHash.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _copyToClipboard(txHash, "TxHash"),
                            icon: const Icon(Icons.copy_rounded, size: 16),
                            label: const Text("Copy Transaction Hash"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.cardElevated,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: const BorderSide(color: Colors.white24),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 5. Section: Audit & Timestamps
                _buildSectionHeader(Icons.info_outline_rounded, "System Audit Details"),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      _buildDetailRow("Timestamp", formattedDate),
                      if (txId.isNotEmpty) ...[
                        const Divider(color: Colors.white10, height: 18),
                        _buildDetailRow("Transaction ID", txId),
                      ],
                      if (payoutRef.isNotEmpty) ...[
                        const Divider(color: Colors.white10, height: 18),
                        _buildDetailRow("Payout Ref", payoutRef),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Bottom Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          final summary = """
=== 777 PARTNER TRANSACTION RECEIPT ===
Status: $statusLabel
Merchant: $merchantName ($merchantEmail)
USDT Amount: $amountUsdt USDT
INR Rate: ₹$rateLockedInr
Total INR: ₹${totalTradeInr.toStringAsFixed(2)}
Network: $network
Partner Commission: +$commUsdt USDT (₹${commInr.toStringAsFixed(2)})
Tx Hash: $txHash
Date: $formattedDate
========================================
""";
                          _copyToClipboard(summary, "Receipt Summary");
                        },
                        icon: const Icon(Icons.share_rounded, size: 16),
                        label: const Text("Copy Summary"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white24),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.mintGreen,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text("Close", style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.mintGreen),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, {bool highlightValue = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13.5),
        ),
        Text(
          value,
          style: TextStyle(
            color: highlightValue ? Colors.white : AppTheme.textPrimary,
            fontWeight: highlightValue ? FontWeight.bold : FontWeight.w600,
            fontSize: highlightValue ? 15 : 13.5,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(partnerTransactionsProvider);
    final dashboardAsync = ref.watch(partnerDashboardProvider);
    final rates = dashboardAsync.asData?.value["rates"] as Map<String, dynamic>?;
    final double sellingRate = (rates?["sellingRate"] as num?)?.toDouble() ?? 93.5;

    return Scaffold(
      backgroundColor: AppTheme.bgCanvas,
      appBar: AppBar(
        title: const Text("Activity Ledger"),
        backgroundColor: AppTheme.bgCanvas,
        elevation: 0,
        actions: [
          LiveRefreshButton(
            onRefresh: () async {
              ref.invalidate(partnerTransactionsProvider);
              ref.invalidate(partnerDashboardProvider);
              await Future.delayed(const Duration(milliseconds: 300));
            },
            tooltip: "Refresh Transactions",
            color: AppTheme.mintGreen,
            successMessage: "Transactions Ledger Synced ✅",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 8.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  style: const TextStyle(color: AppTheme.textPrimary),
                  decoration: InputDecoration(
                    hintText: "Search merchant, amount or hash...",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: AppTheme.textMuted, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = "");
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppTheme.cardSurface,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.borderSubtle),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.borderSubtle),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppTheme.mintGreen, width: 1.5),
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip("All Activity", "all"),
                      const SizedBox(width: 8),
                      _buildFilterChip("Pending Deposits", "pending", dotColor: AppTheme.warningOrange),
                      const SizedBox(width: 8),
                      _buildFilterChip("Approved", "approved", dotColor: AppTheme.mintGreen),
                      const SizedBox(width: 8),
                      _buildFilterChip("Rejected", "rejected", dotColor: AppTheme.dangerRed),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Ledger List
          Expanded(
            child: transactionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.mintGreen)),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.wifi_off_rounded, size: 48, color: AppTheme.warningOrange.withValues(alpha: 0.8)),
                      const SizedBox(height: 14),
                      const Text(
                        "Unable to load transactions",
                        style: TextStyle(color: AppTheme.textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Please check server connection or pull down to retry.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppTheme.textSecondary.withValues(alpha: 0.7), fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: () => ref.invalidate(partnerTransactionsProvider),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text("Retry Now"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.mintGreen,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              data: (transactions) {
                final filtered = transactions.where((tx) {
                  final userObj = (tx["userId"] is Map) ? Map<String, dynamic>.from(tx["userId"] as Map) : null;
                  final merchantName = (tx["userName"] ?? userObj?["name"] ?? "").toString().toLowerCase();
                  final txHash = (tx["txHash"] ?? tx["tx_hash"] ?? "").toString().toLowerCase();
                  final amount = (tx["amountUsdt"] ?? tx["amount_usdt"] ?? "").toString().toLowerCase();
                  final rawStatus = (tx["status"] ?? "").toString().toLowerCase();
                  final statusEnum = _classifyStatus(rawStatus);

                  final matchesSearch = merchantName.contains(_searchQuery) ||
                      txHash.contains(_searchQuery) ||
                      amount.contains(_searchQuery);
                  if (!matchesSearch) return false;

                  if (_statusFilter == "all") return true;
                  if (_statusFilter == "approved") return statusEnum == TxStatus.approved;
                  if (_statusFilter == "pending") return statusEnum == TxStatus.pending;
                  if (_statusFilter == "rejected") return statusEnum == TxStatus.rejected;
                  return true;
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.receipt_outlined, size: 54, color: AppTheme.textMuted.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        const Text(
                          "No transactions found",
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        if (_searchQuery.isNotEmpty || _statusFilter != "all") ...[
                          const SizedBox(height: 6),
                          Text(
                            "Try clearing filters or search term",
                            style: TextStyle(color: AppTheme.textMuted.withValues(alpha: 0.7), fontSize: 12),
                          ),
                        ],
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.mintGreen,
                  backgroundColor: AppTheme.cardSurface,
                  onRefresh: () async => ref.invalidate(partnerTransactionsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    itemCount: filtered.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final tx = filtered[i];
                      final userObj = (tx["userId"] is Map) ? Map<String, dynamic>.from(tx["userId"] as Map) : null;
                      final merchantName = tx["userName"]?.toString() ??
                          userObj?["name"]?.toString() ??
                          tx["merchantName"]?.toString() ??
                          "Merchant Deposit";
                      final rawStatus = tx["status"]?.toString() ?? "pending";
                      final TxStatus statusEnum = _classifyStatus(rawStatus);
                      final Color statusColor = _getStatusColor(statusEnum);
                      final String statusLabel = _getStatusLabel(statusEnum);
                      final IconData statusIcon = _getStatusIcon(statusEnum);

                      final num amountUsdt = (tx["amountUsdt"] as num?) ?? (tx["amount_usdt"] as num?) ?? 0;
                      final num commUsdt = (tx["commissionAmount"] as num?) ?? (tx["commission_amount"] as num?) ?? 0;
                      final double commInr = commUsdt * sellingRate;
                      final String network = (tx["network"]?.toString() ?? "TRC20").toUpperCase();
                      final String txHash = tx["txHash"]?.toString() ?? tx["tx_hash"]?.toString() ?? "";
                      final String dateStr = _formatDate(tx["createdAt"] ?? tx["created_at"]);

                      return Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () => _showTransactionDetailsModal(context, tx, sellingRate),
                          child: Ink(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: AppTheme.cardSurface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: statusColor.withValues(alpha: 0.35),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                // Status Circle Icon
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.15),
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: statusColor.withValues(alpha: 0.4),
                                      width: 1,
                                    ),
                                  ),
                                  child: Icon(statusIcon, color: statusColor, size: 22),
                                ),
                                const SizedBox(width: 14),

                                // Center Info (Merchant, Network, Amount)
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        merchantName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 15,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: AppTheme.cardElevated,
                                              borderRadius: BorderRadius.circular(4),
                                              border: Border.all(color: Colors.white12),
                                            ),
                                            child: Text(
                                              network,
                                              style: const TextStyle(
                                                color: AppTheme.textSecondary,
                                                fontSize: 10,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            "Dep: ${amountUsdt.toStringAsFixed(2)} USDT",
                                            style: const TextStyle(
                                              color: AppTheme.textSecondary,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (txHash.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          txHash.length > 16 ? "${txHash.substring(0, 16)}..." : txHash,
                                          style: const TextStyle(
                                            color: Color(0xFF67E8F9),
                                            fontSize: 10.5,
                                            fontFamily: "monospace",
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),

                                // Right Info (Commission, Status Pill, Chevron)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      "+${commUsdt.toStringAsFixed(2)} USDT",
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 14.5,
                                        color: statusEnum == TxStatus.rejected ? AppTheme.textMuted : AppTheme.mintGreen,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "₹${commInr.toStringAsFixed(2)}",
                                      style: const TextStyle(
                                        color: AppTheme.textSecondary,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    // Status Pill (Red / Yellow / Green)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: statusColor.withValues(alpha: 0.5),
                                          width: 0.8,
                                        ),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ),
                                    if (dateStr.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        dateStr.split(",").first,
                                        style: const TextStyle(color: AppTheme.textMuted, fontSize: 9.5),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(width: 4),
                                const Icon(Icons.chevron_right_rounded, color: AppTheme.textMuted, size: 18),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value, {Color? dotColor}) {
    final isSelected = _statusFilter == value;
    return InkWell(
      onTap: () => setState(() => _statusFilter = value),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.textPrimary : AppTheme.cardSurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? (dotColor ?? AppTheme.textPrimary)
                : (dotColor?.withValues(alpha: 0.4) ?? AppTheme.borderSubtle),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: isSelected ? Colors.black : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : AppTheme.textSecondary,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
