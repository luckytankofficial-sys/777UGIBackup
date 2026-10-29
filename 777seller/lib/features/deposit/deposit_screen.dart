import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../bank_details/bank_provider.dart';
import '../home/rate_provider.dart';
import '../transactions/transactions_provider.dart';

class DepositScreen extends ConsumerStatefulWidget {
  final String? initialMode;
  final String? initialAmount;
  const DepositScreen({super.key, this.initialMode, this.initialAmount});

  @override
  ConsumerState<DepositScreen> createState() => _DepositScreenState();
}

class _DepositScreenState extends ConsumerState<DepositScreen> {
  final _amountFormKey = GlobalKey<FormState>();
  final _proofFormKey = GlobalKey<FormState>();
  
  late final TextEditingController _amountController;
  final _txHashController = TextEditingController();

  static const Map<String, String> _fallbackAddresses = {
    'TRC20': '',
    'BEP20': '',
    'ERC20': '',
    'SOL': '',
  };

  String _selectedNetwork = 'TRC20';
  String _selectedSettlementDuration = '3 Days';
  String _selectedPayoutMode = 'BANK'; // 'BANK', 'UPI', 'HAWALA'
  bool _rateLocked = false;
  double _lockedRate = 92.50;
  double _lockedInrAmount = 0.0;
  String _depositAddress = '';

  Timer? _countdownTimer;
  int _secondsRemaining = 900; 
  bool _isRateExpired = false;

  @override
  void initState() {
    super.initState();
    final initAmt = widget.initialAmount != null && widget.initialAmount!.trim().isNotEmpty
        ? widget.initialAmount!.trim()
        : '200';
    _amountController = TextEditingController(text: initAmt);

    if (widget.initialMode != null && widget.initialMode!.trim().isNotEmpty) {
      final m = widget.initialMode!.trim().toUpperCase();
      if (m.contains('HAWALA')) {
        _selectedPayoutMode = 'HAWALA';
      } else if (m.contains('UPI')) {
        _selectedPayoutMode = 'UPI';
      } else {
        _selectedPayoutMode = 'BANK';
      }
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _amountController.dispose();
    _txHashController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    setState(() {
      _secondsRemaining = 900;
      _isRateExpired = false;
    });
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        setState(() => _isRateExpired = true);
        _countdownTimer?.cancel();
      }
    });
  }

  void _lockRateAndAddress() {
    if (!_amountFormKey.currentState!.validate()) return;
    final rateSettings = ref.read(settingsNotifierProvider);
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    final hawalaMin = rateSettings.hawalaMinLimit > 0 ? rateSettings.hawalaMinLimit : 2000.0;

    if (_selectedPayoutMode == 'HAWALA' && amount < hawalaMin) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red.shade800,
          content: Row(
            children: [
              const Icon(Icons.lock_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Hawala Cash Pickup requires a minimum of ${hawalaMin.toInt()} USDT (Set by Admin). Below this quantity Hawala cannot be processed.',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    setState(() {
      _lockedRate = rateSettings.exchangeRate;
      _lockedInrAmount = amount * _lockedRate;
      _depositAddress = rateSettings.wallets[_selectedNetwork] ?? _fallbackAddresses[_selectedNetwork] ?? 'Error';
      _rateLocked = true;
    });
    _startCountdown();
  }

  void _refreshRate() {
    final rateSettings = ref.read(settingsNotifierProvider);
    final amount = double.tryParse(_amountController.text) ?? 0.0;
    setState(() {
      _lockedRate = rateSettings.exchangeRate;
      _lockedInrAmount = amount * _lockedRate;
    });
    _startCountdown();
  }

  String _formatTimer(int totalSeconds) {
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  String _formatIndianCurrency(double value) {
    return NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 2).format(value);
  }

  Future<void> _submitDepositProof() async {
    if (!_proofFormKey.currentState!.validate()) return;
    if (_isRateExpired) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Rate lock expired. Please refresh.')));
      return;
    }
    final amount = double.parse(_amountController.text);
    final result = await ref.read(transactionsNotifierProvider.notifier).createDeposit(
          amountUsdt: amount,
          network: _selectedNetwork,
          txHash: _txHashController.text.trim(),
          payoutMode: _selectedPayoutMode,
        );
    if (result != null && mounted) {
      context.replace('/tracker/${result.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final txState = ref.watch(transactionsNotifierProvider);
    final bankState = ref.watch(bankDetailsNotifierProvider);

    final isBankComplete = bankState.accountNumber.trim().isNotEmpty ||
        bankState.upiId.trim().isNotEmpty;

    if (!isBankComplete) {
      return AppScaffold(
        appBar: AppBar(title: const Text('Sell USDT')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.lock_rounded, size: 48, color: Colors.orange.shade600),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Bank Account Required',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'To receive INR payouts for your USDT trades, you must configure your bank account or UPI details before initiating a trade.',
                      style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurfaceVariant, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton.icon(
                      onPressed: () => context.push('/bank-details'),
                      icon: const Icon(Icons.account_balance_rounded),
                      label: const Text('CONFIGURE BANK DETAILS NOW'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return AppScaffold(
      appBar: AppBar(title: const Text('Sell USDT')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_rateLocked) ...[
              _buildStepTitle(context, '1. Set Amount', 'Choose how much USDT you want to sell'),
              const SizedBox(height: 16),
              Form(
                key: _amountFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))],
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                        hintText: 'Enter USDT amount',
                        suffixText: 'USDT',
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a deposit amount';
                        }
                        final amount = double.tryParse(value.trim()) ?? 0;
                        if (amount < 200) {
                          return 'Minimum deposit amount is 200 USDT';
                        }
                        return null;
                      },
                      onChanged: (_) => setState(() {}),
                    ),
                    if ((_amountController.text.trim().isNotEmpty) && (double.tryParse(_amountController.text.trim()) ?? 0) < 200) ...[
                      const SizedBox(height: 12),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.error.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.colorScheme.error.withValues(alpha: 0.4)),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.warning_amber_rounded, color: theme.colorScheme.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Minimum deposit amount is 200 USDT. Please enter 200 or more.',
                                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _buildStepTitle(context, '2. Payout Mode', 'Choose how you want to receive your INR payout'),
              const SizedBox(height: 16),
              _buildPayoutModeSelector(context),
              const SizedBox(height: 24),
              _buildStepTitle(context, '3. Settlement Plan', 'Select your preferred payout duration'),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _selectedSettlementDuration,
                decoration: const InputDecoration(labelText: 'Payout Speed'),
                items: const [
                  DropdownMenuItem(value: '2 Days', child: Text('2 Days (Express - High Risk)')),
                  DropdownMenuItem(value: '3 Days', child: Text('3 Days (Standard - Safe)')),
                  DropdownMenuItem(value: '4 Days', child: Text('4 Days (Secure - Recommended)')),
                ],
                onChanged: (val) => val != null ? setState(() => _selectedSettlementDuration = val) : null,
              ),
              if (_selectedSettlementDuration == '2 Days') ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: theme.colorScheme.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Icon(Icons.warning_rounded, color: theme.colorScheme.error, size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Note: Express transfers carry higher risk of bank scrutiny.', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 24),
              _buildStepTitle(context, '4. Network', 'Choose blockchain network for deposit'),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: ['TRC20', 'BEP20', 'ERC20', 'SOL'].map((net) => ChoiceChip(
                  label: Text(net),
                  selected: _selectedNetwork == net,
                  onSelected: (val) => val ? setState(() => _selectedNetwork = net) : null,
                )).toList(),
              ),
              const SizedBox(height: 40),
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
                    onTap: _lockRateAndAddress,
                    borderRadius: BorderRadius.circular(16),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 18),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.lock_clock_rounded, color: Colors.white, size: 22),
                          SizedBox(width: 10),
                          Text(
                            'LOCK RATE & CONTINUE',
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
            ] else ...[
              _buildRateLockCard(context),
              const SizedBox(height: 24),
              _buildDepositInfoCard(context),
              const SizedBox(height: 32),
              _buildStepTitle(context, 'Submit Proof', 'Paste your transaction hash (TXID)'),
              const SizedBox(height: 16),
              Form(
                key: _proofFormKey,
                child: TextFormField(
                  controller: _txHashController,
                  decoration: const InputDecoration(labelText: 'TXID / Hash', hintText: 'Enter transaction hash'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Required' : (v.length < 16 ? 'Invalid hash' : null),
                ),
              ),
              const SizedBox(height: 24),
              if (txState.error != null) Text(txState.error!, style: TextStyle(color: theme.colorScheme.error)),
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
                    onTap: txState.loading ? null : _submitDepositProof,
                    borderRadius: BorderRadius.circular(16),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Center(
                        child: txState.loading
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                            : const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                                  SizedBox(width: 10),
                                  Text(
                                    'SUBMIT PROOF',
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
              ),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: () => setState(() => _rateLocked = false), child: const Text('CANCEL')),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStepTitle(BuildContext context, String title, String subtitle) {
    final theme = Theme.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: theme.textTheme.titleMedium),
      Text(subtitle, style: theme.textTheme.bodySmall),
    ]);
  }

  Widget _buildRateLockCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primary.withValues(alpha: 0.05),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Locked Rate', style: theme.textTheme.bodyMedium),
              Text(_formatIndianCurrency(_lockedRate), style: theme.textTheme.titleLarge?.copyWith(color: theme.colorScheme.primary)),
            ]),
            const SizedBox(height: 8),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('You will receive', style: theme.textTheme.bodyMedium),
              Text(_formatIndianCurrency(_lockedInrAmount), style: theme.textTheme.titleLarge),
            ]),
            const Divider(height: 32),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.timer_outlined, size: 18, color: _isRateExpired ? theme.colorScheme.error : theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(_isRateExpired ? 'Rate Expired' : 'Expires in ${_formatTimer(_secondsRemaining)}', style: theme.textTheme.labelLarge?.copyWith(color: _isRateExpired ? theme.colorScheme.error : theme.colorScheme.primary)),
              if (_isRateExpired) IconButton(onPressed: _refreshRate, icon: const Icon(Icons.refresh_rounded, size: 20)),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _buildDepositInfoCard(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Send exactly ${_amountController.text} USDT ($_selectedNetwork)', style: theme.textTheme.titleSmall),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
              child: QrImageView(data: _depositAddress, size: 160, version: QrVersions.auto),
            ),
            const SizedBox(height: 20),
            InkWell(
              onTap: () {
                Clipboard.setData(ClipboardData(text: _depositAddress));
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Address copied')));
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: theme.colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    Expanded(child: Text(_depositAddress, style: const TextStyle(fontSize: 12, fontFamily: 'monospace'), overflow: TextOverflow.ellipsis)),
                    const SizedBox(width: 8),
                    const Icon(Icons.copy_rounded, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('Only send USDT via $_selectedNetwork. Other assets will be lost.', style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildPayoutModeSelector(BuildContext context) {
    final theme = Theme.of(context);
    final rateSettings = ref.watch(settingsNotifierProvider);
    final hawalaMin = rateSettings.hawalaMinLimit > 0 ? rateSettings.hawalaMinLimit : 2000.0;
    final currentAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    final isHawalaEligible = currentAmount >= hawalaMin;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildPayoutModeCard(
                title: 'Bank Transfer',
                subtitle: 'IMPS / NEFT',
                icon: Icons.account_balance_rounded,
                selected: _selectedPayoutMode == 'BANK',
                onTap: () => setState(() => _selectedPayoutMode = 'BANK'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPayoutModeCard(
                title: 'UPI Instant',
                subtitle: 'Zero delay',
                icon: Icons.bolt_rounded,
                selected: _selectedPayoutMode == 'UPI',
                onTap: () => setState(() => _selectedPayoutMode = 'UPI'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Hawala Option Card with Admin requirement logic
        InkWell(
          onTap: isHawalaEligible
              ? () => setState(() => _selectedPayoutMode = 'HAWALA')
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: Colors.red.shade800,
                      content: Row(
                        children: [
                          const Icon(Icons.lock_rounded, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Hawala is Allowed for minimum ${hawalaMin.toInt()} USDT. Enter ${hawalaMin.toInt()} or more to unlock.',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
          borderRadius: BorderRadius.circular(16),
          child: Material(
            color: isHawalaEligible
                ? (_selectedPayoutMode == 'HAWALA'
                    ? theme.colorScheme.primary.withValues(alpha: 0.12)
                    : theme.cardColor)
                : Colors.red.shade900.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isHawalaEligible
                      ? (_selectedPayoutMode == 'HAWALA'
                          ? const Color(0xFF138808)
                          : theme.dividerColor.withValues(alpha: 0.2))
                      : Colors.red.shade800.withValues(alpha: 0.4),
                  width: _selectedPayoutMode == 'HAWALA' ? 2 : 1,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isHawalaEligible
                          ? (const Color(0xFF138808).withValues(alpha: 0.15))
                          : (Colors.red.shade900.withValues(alpha: 0.2)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isHawalaEligible ? Icons.handshake_rounded : Icons.lock_outline_rounded,
                      color: isHawalaEligible ? const Color(0xFF138808) : Colors.redAccent,
                      size: 22,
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
                              'Hawala Cash Pickup',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: isHawalaEligible ? null : Colors.white60,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isHawalaEligible
                                    ? Colors.green.withValues(alpha: 0.2)
                                    : Colors.amber.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isHawalaEligible ? 'ALLOWED' : 'MIN ${hawalaMin.toInt()} USDT',
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isHawalaEligible ? Colors.greenAccent : Colors.amberAccent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isHawalaEligible
                              ? 'Hawala is Allowed (Minimum ${hawalaMin.toInt()} USDT)'
                              : 'Hawala is Allowed for ${hawalaMin.toInt()}+ USDT orders.',
                          style: TextStyle(
                            fontSize: 11,
                            color: isHawalaEligible ? Colors.grey : Colors.amber.shade300,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_selectedPayoutMode == 'HAWALA' && isHawalaEligible)
                    const Icon(Icons.check_circle_rounded, color: Color(0xFF138808)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPayoutModeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final cardBg = selected ? theme.colorScheme.primary.withValues(alpha: 0.12) : theme.cardColor;
    return Material(
      color: cardBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.2),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0xFF138808) : theme.dividerColor.withValues(alpha: 0.2),
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: selected ? const Color(0xFF138808) : Colors.grey, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

