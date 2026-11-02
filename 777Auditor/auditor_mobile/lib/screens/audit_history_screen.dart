import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../core/models/audit_record.dart';
import '../core/theme/app_theme.dart';
import '../services/audit_history_service.dart';
import '../services/auth_service.dart';
import '../services/pdf_export_service.dart';

class AuditHistoryScreen extends StatefulWidget {
  const AuditHistoryScreen({super.key});

  @override
  State<AuditHistoryScreen> createState() => _AuditHistoryScreenState();
}

class _AuditHistoryScreenState extends State<AuditHistoryScreen> {
  final _searchController = TextEditingController();
  List<AuditRecord> _records = [];
  bool _isLoading = false;
  Map<String, String> _partnerProfile = {};

  @override
  void initState() {
    super.initState();
    _loadPartner();
    _loadHistory();
    AuditHistoryService.historyNotifier.addListener(_onHistoryUpdated);
  }

  void _onHistoryUpdated() {
    if (mounted) {
      setState(() {
        _records = AuditHistoryService.historyNotifier.value;
      });
    }
  }

  void _loadPartner() async {
    final profile = await AuthService.syncCurrentPartnerProfile();
    if (mounted) {
      setState(() {
        _partnerProfile = profile;
      });
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _isLoading = true);
    final list = await AuditHistoryService.getHistory();
    if (mounted) {
      setState(() {
        _records = list;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    AuditHistoryService.historyNotifier.removeListener(_onHistoryUpdated);
    _searchController.dispose();
    super.dispose();
  }

  List<AuditRecord> get _filteredRecords {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) return _records;
    return _records.where((r) {
      return r.txHash.toLowerCase().contains(query) ||
          r.networkName.toLowerCase().contains(query) ||
          r.senderAddress.toLowerCase().contains(query) ||
          r.recipientAddress.toLowerCase().contains(query) ||
          r.amount.contains(query);
    }).toList();
  }

  void _exportFullLedger() async {
    if (_records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'No audit records available to export',
            style: GoogleFonts.plusJakartaSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    final ok = await PdfExportService.exportLedgerPdf(
      records: _records,
      agentInfo: _partnerProfile,
    );
    if (mounted) {
      setState(() => _isLoading = false);
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'PDF export cancelled or failed',
              style: GoogleFonts.plusJakartaSans(color: Colors.white),
            ),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  void _exportSinglePdf(AuditRecord record) async {
    final ok = await PdfExportService.exportSingleAuditPdf(
      record,
      agentInfo: _partnerProfile,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Export cancelled or failed',
            style: GoogleFonts.plusJakartaSans(color: Colors.white),
          ),
          backgroundColor: AppTheme.error,
        ),
      );
    }
  }

  void _showRecordDetails(AuditRecord record) {
    final dateStr = DateFormat('dd MMM yyyy, hh:mm:ss a').format(record.timestamp);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.darkSurfaceElevated,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: AppTheme.darkBorderColor),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppTheme.darkBorderColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Audit Certificate Details',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.darkTextPrimary,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: AppTheme.darkTextSecondary),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  'Audited on $dateStr by ${record.auditedBy}${record.agentCode != null && record.agentCode!.isNotEmpty ? " (${record.agentCode})" : ""}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppTheme.darkTextSecondary,
                  ),
                ),
                if (record.agentEmail != null && record.agentEmail!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Agent Email: ${record.agentEmail}${record.agentPhone != null && record.agentPhone!.isNotEmpty ? " • Phone: ${record.agentPhone}" : ""}',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppTheme.darkTextSecondary.withValues(alpha: 0.8),
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Status Badges
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: record.isOriginal
                        ? AppTheme.primaryColor.withValues(alpha: 0.12)
                        : AppTheme.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: record.isOriginal
                          ? AppTheme.primaryColor.withValues(alpha: 0.4)
                          : AppTheme.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        record.isOriginal ? Icons.verified_rounded : Icons.warning_rounded,
                        color: record.isOriginal ? AppTheme.primaryColor : AppTheme.error,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          record.isOriginal
                              ? 'ORIGINAL USDT (100% GENUINE) ✅'
                              : 'CRITICAL FRAUD: FAKE / FLASH USDT ❌',
                          style: GoogleFonts.plusJakartaSans(
                            color: record.isOriginal ? AppTheme.primaryLight : AppTheme.error,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: record.receivedInAdminWallet
                        ? AppTheme.primaryColor.withValues(alpha: 0.12)
                        : AppTheme.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: record.receivedInAdminWallet
                          ? AppTheme.primaryColor.withValues(alpha: 0.4)
                          : AppTheme.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        record.receivedInAdminWallet ? Icons.account_balance_wallet_rounded : Icons.info_outline_rounded,
                        color: record.receivedInAdminWallet ? AppTheme.primaryColor : AppTheme.warning,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          record.receivedInAdminWallet
                              ? 'RECEIVED IN YOUR WALLET ✅'
                              : 'NOT RECEIVED IN YOUR WALLET ⚠️',
                          style: GoogleFonts.plusJakartaSans(
                            color: record.receivedInAdminWallet ? AppTheme.primaryLight : AppTheme.warning,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                _buildModalDetailRow('Amount', '${record.amount} ${record.currency}', isPrimary: true),
                _buildModalDetailRow('Network', record.networkName),
                _buildModalDetailRow('Transaction Hash', record.txHash, canCopy: true),
                _buildModalDetailRow('Sender (From)', record.senderAddress, canCopy: true),
                _buildModalDetailRow('Recipient (To)', record.recipientAddress, canCopy: true),
                if (record.adminWalletConfig.isNotEmpty)
                  _buildModalDetailRow('Admin Wallet Match', record.adminWalletConfig, canCopy: true),
                if (record.tokenContract.isNotEmpty)
                  _buildModalDetailRow('Official Contract', record.tokenContract, canCopy: true),
                _buildModalDetailRow('Block Height', record.blockHeight.isEmpty ? 'Confirmed' : record.blockHeight),
                _buildModalDetailRow('Network Fee', record.networkFee.isEmpty ? 'Standard' : record.networkFee),
                const SizedBox(height: 20),

                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _exportSinglePdf(record);
                  },
                  icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                  label: const Text('SHARE AUDIT PDF TO ADMIN'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 50),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModalDetailRow(String label, String value, {bool isPrimary = false, bool canCopy = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.darkSurfaceColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.darkBorderColor),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 10,
                    color: AppTheme.darkTextMuted,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value.isEmpty ? 'N/A' : value,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: isPrimary ? 15 : 12,
                    fontWeight: isPrimary ? FontWeight.bold : FontWeight.w500,
                    color: isPrimary ? AppTheme.primaryLight : AppTheme.darkTextPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (canCopy && value.isNotEmpty)
            IconButton(
              icon: Icon(Icons.copy_rounded, size: 16, color: AppTheme.darkTextSecondary),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Copied: $label'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredRecords;
    final totalCount = _records.length;
    final genuineCount = _records.where((r) => r.isOriginal).length;
    final fraudCount = _records.where((r) => !r.isOriginal).length;

    return RefreshIndicator(
      onRefresh: _loadHistory,
      color: AppTheme.primaryColor,
      backgroundColor: AppTheme.darkSurfaceColor,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // 1. Top Ledger Header & Summary Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: AppTheme.cardDecoration(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'AUDIT LEDGER STATEMENT',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primaryLight,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Complete local history of all blockchain transaction audits',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppTheme.darkTextSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 3 Metric Chips (Total Audits, Genuine Audits, Fraud / Alerts)
                    Row(
                      children: [
                        _buildMetricChip('Total Audits', '$totalCount', AppTheme.darkTextPrimary),
                        const SizedBox(width: 8),
                        _buildMetricChip('Genuine Audits', '$genuineCount', AppTheme.primaryLight),
                        const SizedBox(width: 8),
                        _buildMetricChip('Fraud / Alerts', '$fraudCount', AppTheme.error),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Full-width Export PDF button
                    ElevatedButton.icon(
                      onPressed: _isLoading ? null : _exportFullLedger,
                      icon: const Icon(Icons.picture_as_pdf_rounded, size: 18, color: Colors.white),
                      label: Text(
                        'EXPORT AUDIT LEDGER (PDF)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2. Search Field
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                style: GoogleFonts.plusJakartaSans(color: AppTheme.darkTextPrimary, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search by Tx Hash, Network or Amount...',
                  prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppTheme.primaryColor),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        )
                      : null,
                ),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // 3. Records List or Empty State
          if (filtered.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.darkSurfaceColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.darkBorderColor),
                        ),
                        child: Icon(
                          Icons.history_rounded,
                          size: 40,
                          color: AppTheme.darkTextMuted.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _records.isEmpty ? 'No Audit Records Yet' : 'No Matching Audits Found',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.darkTextSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _records.isEmpty
                            ? 'Run a transaction hash audit from the Home tab.\nAudited transactions and fraud detections will appear here.'
                            : 'Try searching with a different transaction hash or clear search.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          color: AppTheme.darkTextMuted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _buildAuditCard(filtered[index]),
                  childCount: filtered.length,
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildMetricChip(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: AppTheme.darkSurfaceElevated,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.darkBorderColor),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.darkTextMuted,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAuditCard(AuditRecord record) {
    final dateStr = DateFormat('dd MMM, hh:mm a').format(record.timestamp);
    final shortHash = record.txHash.length > 16
        ? '${record.txHash.substring(0, 8)}...${record.txHash.substring(record.txHash.length - 8)}'
        : record.txHash;

    final isGenuine = record.isOriginal;
    final isOurWallet = record.receivedInAdminWallet;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppTheme.cardDecoration(),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _showRecordDetails(record),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Network & Date
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          record.networkName,
                          style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.primaryLight,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        dateStr,
                        style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.darkTextMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_outlined, size: 18, color: AppTheme.primaryColor),
                    tooltip: 'Share Audit PDF',
                    onPressed: () => _exportSinglePdf(record),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Amount Transferred
              Text(
                '${record.amount} ${record.currency}',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkTextPrimary,
                ),
              ),
              const SizedBox(height: 10),

              // Dual Status Indicators
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: isGenuine
                            ? AppTheme.primaryColor.withValues(alpha: 0.1)
                            : AppTheme.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isGenuine
                              ? AppTheme.primaryColor.withValues(alpha: 0.3)
                              : AppTheme.error.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isGenuine ? Icons.check_circle_rounded : Icons.cancel_rounded,
                            size: 14,
                            color: isGenuine ? AppTheme.primaryColor : AppTheme.error,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isGenuine ? 'Genuine Audit' : 'Fraud / Alert',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isGenuine ? AppTheme.primaryLight : AppTheme.error,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                      decoration: BoxDecoration(
                        color: isOurWallet
                            ? AppTheme.primaryColor.withValues(alpha: 0.1)
                            : AppTheme.warning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isOurWallet
                              ? AppTheme.primaryColor.withValues(alpha: 0.3)
                              : AppTheme.warning.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isOurWallet ? Icons.account_balance_wallet_rounded : Icons.warning_amber_rounded,
                            size: 14,
                            color: isOurWallet ? AppTheme.primaryColor : AppTheme.warning,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              isOurWallet ? 'Your Wallet' : 'External Wallet',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: isOurWallet ? AppTheme.primaryLight : AppTheme.warning,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Tx Hash
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Hash: $shortHash',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        color: AppTheme.darkTextSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: record.txHash));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Hash copied to clipboard'),
                          duration: Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: Icon(Icons.copy_rounded, size: 14, color: AppTheme.darkTextMuted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
