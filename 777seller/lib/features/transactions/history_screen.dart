import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/network/statement_generator.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../auth/auth_provider.dart';
import 'transactions_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String _selectedStatusFilter = 'all';
  String _selectedDateFilter = 'all';

  List<TransactionModel> _applyFilters(List<TransactionModel> list) {
    var filtered = List<TransactionModel>.from(list);
    if (_selectedStatusFilter != 'all') {
      filtered = filtered.where((tx) => _selectedStatusFilter == 'paid'
          ? (tx.status == 'paid' || tx.status == 'approved' || tx.payout?.status == 'paid')
          : tx.status.toLowerCase() == _selectedStatusFilter).toList();
    }
    if (_selectedDateFilter != 'all') {
      final now = DateTime.now();
      final cutOff = _selectedDateFilter == 'week' ? now.subtract(const Duration(days: 7)) : now.subtract(const Duration(days: 30));
      filtered = filtered.where((tx) => (DateTime.tryParse(tx.createdAt) ?? now).isAfter(cutOff)).toList();
    }
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return filtered;
  }

  String _formatIndianCurrency(double value) {
    return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2).format(value);
  }

  Future<void> _openBlockExplorer(TransactionModel tx) async {
    final url = Uri.parse((tx.network == 'TRC20' ? 'https://tronscan.org/#/transaction/' : 'https://bscscan.com/tx/') + tx.txHash);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        Clipboard.setData(ClipboardData(text: tx.txHash));
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('TXID copied to clipboard.')));
      }
    } catch (e) {
      Clipboard.setData(ClipboardData(text: tx.txHash));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final txState = ref.watch(transactionsNotifierProvider);
    final filteredList = _applyFilters(txState.transactions);

    return AppScaffold(
      appBar: AppBar(
        title: const Text('Trades Ledger'),
        actions: [
          IconButton(
            icon: const Icon(Icons.description_outlined),
            onPressed: () async {
              final user = ref.read(authProvider).user;
              if (user != null && filteredList.isNotEmpty) {
                await StatementGenerator.generateAndShare(user: user, transactions: filteredList);
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildFilterGroup(
                    context,
                    label: 'Status',
                    options: ['all', 'pending', 'verified', 'paid', 'rejected'],
                    groupValue: _selectedStatusFilter,
                    onSelected: (v) => setState(() => _selectedStatusFilter = v),
                  ),
                  const SizedBox(width: 16),
                  _buildFilterGroup(
                    context,
                    label: 'Time',
                    options: ['all', 'week', 'month'],
                    groupValue: _selectedDateFilter,
                    onSelected: (v) => setState(() => _selectedDateFilter = v),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(transactionsNotifierProvider.notifier).fetchDashboard(),
              child: filteredList.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.history_rounded, size: 64, color: theme.colorScheme.outline),
                          const SizedBox(height: 16),
                          Text('No trades found', style: theme.textTheme.titleMedium),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(20),
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) => _buildTradeCard(context, filteredList[index]),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterGroup(BuildContext context, {required String label, required List<String> options, required String groupValue, required ValueChanged<String> onSelected}) {
    return Row(
      children: [
        Text('$label: ', style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(width: 8),
        ...options.map((opt) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(opt[0].toUpperCase() + opt.substring(1), style: const TextStyle(fontSize: 10)),
            selected: groupValue == opt,
            onSelected: (val) => val ? onSelected(opt) : null,
            visualDensity: VisualDensity.compact,
          ),
        )),
      ],
    );
  }

  Widget _buildTradeCard(BuildContext context, TransactionModel tx) {
    final theme = Theme.of(context);
    final date = DateTime.tryParse(tx.createdAt)?.toLocal() ?? DateTime.now();
    final isPaid = tx.payout?.status == 'paid' || tx.status == 'paid';
    final color = isPaid ? theme.colorScheme.primary : (tx.status == 'rejected' ? theme.colorScheme.error : Colors.orange);

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: ListTile(
        onTap: () => _showReceiptModal(context, tx),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('${tx.amountUsdt} USDT', style: theme.textTheme.titleMedium),
            Text(_formatIndianCurrency(tx.amountUsdt * tx.rateLockedInr), style: theme.textTheme.titleMedium),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(DateFormat('dd MMM, hh:mm a').format(date), style: theme.textTheme.bodySmall),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
                child: Text(isPaid ? 'PAID' : tx.status.toUpperCase(), style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showReceiptModal(BuildContext context, TransactionModel tx) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Trade Summary', style: theme.textTheme.headlineMedium),
            const SizedBox(height: 24),
            _buildRow('Status', tx.status.toUpperCase()),
            _buildRow('Network', tx.network),
            _buildRow('Amount', '${tx.amountUsdt} USDT'),
            _buildRow('Rate', '₹${tx.rateLockedInr.toStringAsFixed(2)}'),
            const Divider(height: 32),
            _buildRow('Total Payout', _formatIndianCurrency(tx.amountUsdt * tx.rateLockedInr), isBold: true),
            if (tx.payout?.payoutReference != null) _buildRow('UTR / Ref', tx.payout!.payoutReference!),
            const SizedBox(height: 24),
            Text('TXID Hash', style: theme.textTheme.labelSmall),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
              child: SelectableText(tx.txHash, style: const TextStyle(fontSize: 11, fontFamily: 'monospace')),
            ),
            const SizedBox(height: 32),
            ElevatedButton(onPressed: () => _openBlockExplorer(tx), child: const Text('VIEW ON EXPLORER')),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isBold = false}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(value, style: theme.textTheme.bodyMedium?.copyWith(fontWeight: isBold ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }
}

