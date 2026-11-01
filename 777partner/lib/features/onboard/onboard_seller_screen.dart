import "../../core/env_config.dart";
import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:url_launcher/url_launcher.dart";
import "../../core/theme/theme.dart";
import "../../core/utils/telegram_help_desk.dart";
import "../../core/widgets/live_refresh_button.dart";
import "../dashboard/partner_providers.dart";

class OnboardSellerScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateToProfile;

  const OnboardSellerScreen({super.key, this.onNavigateToProfile});

  @override
  ConsumerState<OnboardSellerScreen> createState() => _OnboardSellerScreenState();
}

class _OnboardSellerScreenState extends ConsumerState<OnboardSellerScreen> {
  final _bankNameController = TextEditingController();
  final _holderNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _confirmAccountNumberController = TextEditingController();
  final _ifscController = TextEditingController();
  final _upiController = TextEditingController();
  bool _isSavingBank = false;
  bool _isPopulated = false;

  static const List<String> _indianBanks = [
    "State Bank of India",
    "Punjab National Bank",
    "Bank of Baroda",
    "Canara Bank",
    "Union Bank of India",
    "Bank of India",
    "Central Bank of India",
    "Indian Bank",
    "UCO Bank",
    "Indian Overseas Bank",
    "Punjab & Sind Bank",
    "HDFC Bank",
    "ICICI Bank",
    "Axis Bank",
    "Kotak Mahindra Bank",
    "IndusInd Bank",
    "YES Bank",
    "IDFC FIRST Bank",
    "Federal Bank",
    "South Indian Bank",
    "RBL Bank",
    "Bandhan Bank",
    "IDBI Bank",
    "Paytm Payments Bank",
    "Airtel Payments Bank",
    "Other Bank",
  ];

  @override
  void dispose() {
    _bankNameController.dispose();
    _holderNameController.dispose();
    _accountNumberController.dispose();
    _confirmAccountNumberController.dispose();
    _ifscController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  void _openBankSelector() {
    showDialog(
      context: context,
      builder: (dContext) {
        String searchQuery = "";
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filteredBanks = _indianBanks.where((b) {
              return b.toLowerCase().contains(searchQuery.toLowerCase());
            }).toList();

            return Dialog(
              backgroundColor: AppTheme.cardSurface,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Select Bank",
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: AppTheme.textMuted),
                          onPressed: () => Navigator.pop(dContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      autofocus: false,
                      style: const TextStyle(color: AppTheme.textPrimary),
                      decoration: InputDecoration(
                        hintText: "Search bank (SBI, HDFC, PNB)...",
                        hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                        prefixIcon: const Icon(Icons.search, color: AppTheme.textMuted, size: 20),
                        filled: true,
                        fillColor: AppTheme.cardElevated,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                      onChanged: (val) {
                        setDialogState(() => searchQuery = val);
                      },
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: MediaQuery.of(context).size.height * 0.40,
                        ),
                        child: ListView.separated(
                          shrinkWrap: true,
                          itemCount: filteredBanks.length,
                          separatorBuilder: (_, _) => const Divider(color: AppTheme.borderSubtle, height: 1),
                          itemBuilder: (ctx, i) {
                            final bName = filteredBanks[i];
                            final isSelected = _bankNameController.text == bName;
                            return ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              title: Text(
                                bName,
                                style: TextStyle(
                                  color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  fontSize: 14,
                                ),
                              ),
                              trailing: isSelected
                                  ? const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 20)
                                  : null,
                              onTap: () {
                                setState(() {
                                  _bankNameController.text = bName;
                                });
                                Navigator.pop(dContext);
                              },
                            );
                          },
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

  Future<void> _saveDirectBankDetails(Map<String, dynamic> partner) async {
    final bName = _bankNameController.text.trim();
    final holder = _holderNameController.text.trim();
    final acc = _accountNumberController.text.trim();
    final confirmAcc = _confirmAccountNumberController.text.trim();
    final ifsc = _ifscController.text.trim().toUpperCase();
    final upi = _upiController.text.trim();

    if (bName.isEmpty) {
      _showWarningSnackBar("Please select or enter your Bank Name");
      return;
    }
    if (holder.isEmpty) {
      _showWarningSnackBar("Please enter Account Holder Legal Name");
      return;
    }
    if (acc.isEmpty || acc.length < 9) {
      _showWarningSnackBar("Please enter a valid Bank Account Number (minimum 9 digits)");
      return;
    }
    if (acc != confirmAcc) {
      _showWarningSnackBar("Bank Account Numbers do not match!");
      return;
    }
    if (ifsc.isEmpty || ifsc.length != 11) {
      _showWarningSnackBar("Please enter a valid 11-character IFSC Code (e.g. SBIN0001234)");
      return;
    }

    try {
      setState(() => _isSavingBank = true);
      final service = ref.read(partnerActionServiceProvider);
      final success = await service.saveBankDetails(
        bankName: bName,
        accountHolderName: holder,
        accountNumber: acc,
        ifscCode: ifsc,
        upiId: upi,
      );

      if (!mounted) return;

      if (success) {
        ref.invalidate(partnerBankDetailsProvider);
        ref.invalidate(partnerDashboardProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Payout Bank Details Saved Successfully! Onboarding Suite Unlocked.",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.mintGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Failed to save bank details. Please verify your internet connection.",
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.dangerRed,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: AppTheme.dangerRed,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSavingBank = false);
      }
    }
  }

  void _showWarningSnackBar(String msg) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(msg)),
          ],
        ),
        backgroundColor: AppTheme.dangerRed,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text("$label copied to clipboard!"),
          ],
        ),
        backgroundColor: AppTheme.primaryColor,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _shareWhatsApp(String referralLink, String referralCode) async {
    final msg = """🚀 777 USDT Gateway India

💱 Official Merchant & Seller Portal

Welcome to 777 Gateway. Complete your merchant registration at our official secure portal below to begin selling USDT:

🔗 Official Registration Portal:
$referralLink

⚡ Instant Account Setup
🌐 Direct INR Settlement to Bank / UPI
📲 Dedicated Desk Support

Please ensure you provide valid credentials during onboarding.""";

    final encoded = Uri.encodeComponent(msg);
    final nativeUri = Uri.parse("whatsapp://send?text=$encoded");
    final httpsUri = Uri.parse("https://api.whatsapp.com/send?text=$encoded");

    try {
      final launched = await launchUrl(nativeUri, mode: LaunchMode.externalNonBrowserApplication);
      if (!launched) {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          _copyToClipboard(msg, "Invite Message");
        }
      }
    }
  }

  Future<void> _shareTelegram(String referralLink, String referralCode) async {
    final msg = """🚀 777 USDT Gateway India

💱 Official Merchant & Seller Portal

Welcome to 777 Gateway. Complete your merchant registration at our official secure portal below to begin selling USDT:

🔗 Official Registration Portal:
$referralLink

⚡ Instant Account Setup
🌐 Direct INR Settlement to Bank / UPI
📲 Dedicated Desk Support

Please ensure you provide valid credentials during onboarding.""";

    final encoded = Uri.encodeComponent(msg);
    final nativeUri = Uri.parse("tg://msg?text=$encoded");
    final httpsUri = Uri.parse("https://t.me/share/url?url=${Uri.encodeComponent(referralLink)}&text=$encoded");

    try {
      final launched = await launchUrl(nativeUri, mode: LaunchMode.externalNonBrowserApplication);
      if (!launched) {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          _copyToClipboard(referralLink, "Referral Link");
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dashboardAsync = ref.watch(partnerDashboardProvider);

    return Scaffold(
      backgroundColor: AppTheme.darkBackgroundColor,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text("Onboard Merchants"),
        actions: [
          LiveRefreshButton(
            onRefresh: () async {
              ref.invalidate(partnerDashboardProvider);
              await Future.delayed(const Duration(milliseconds: 300));
            },
            tooltip: "Refresh Status",
            successMessage: "Partner Status Synced ✅",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: dashboardAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
        error: (err, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off_rounded, size: 48, color: AppTheme.error),
                const SizedBox(height: 12),
                Text("Connection error: $err", style: const TextStyle(color: AppTheme.darkTextSecondary)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(partnerDashboardProvider),
                  child: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
        data: (data) {
          final partner = (data["partner"] as Map<String, dynamic>?) ?? {};
          final bank = (partner["bankDetails"] as Map<String, dynamic>?) ?? {};

          final partnerName = partner["name"]?.toString() ?? "Partner Agent";
          final partnerEmail = partner["email"]?.toString() ?? "";
          final referralCode = partner["referralCode"]?.toString() ?? "AGENT001";
          final commPercent = (partner["commissionPercent"] as num?)?.toDouble() ?? 0.50;
          final String rawUrl = data["sellerSignupUrl"]?.toString().trim() ?? "";
          final String referralLink = (rawUrl.isNotEmpty && !rawUrl.contains("backend777") && !rawUrl.contains("loca.lt"))
              ? rawUrl
              : "https://${EnvConfig.sellerHost}/signup?ref=$referralCode";

          // Bank Details completeness check
          final hasAccount = (bank["accountNumber"]?.toString().trim().isNotEmpty ?? false);
          final hasUpi = (bank["upiId"]?.toString().trim().isNotEmpty ?? false);
          final isBankComplete = hasAccount || hasUpi;

          // ==========================================================
          // 1. DIRECT BANK DETAILS FORM (Directly opens if Bank Details Incomplete)
          // ==========================================================
          if (!isBankComplete) {
            return _buildBankDetailsForm(partner, bank, partnerName, referralCode, partnerEmail);
          }

          // ==========================================================
          // 2. UNLOCKED VIEW (Full Merchant Onboarding Suite)
          // ==========================================================
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(18.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Hero Banner
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: AppTheme.heroCardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.asset(
                                  "assets/partner_logo.jpeg",
                                  width: 38,
                                  height: 38,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                "SELLER ONBOARDING",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              "${commPercent.toStringAsFixed(2)}% Commission",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        "Onboard Sellers & Grow Your Network",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Every seller you register automatically earns you ${commPercent.toStringAsFixed(2)}% net commission on every USDT trade they complete.",
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Card 1: VIP Referral Link Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.link_rounded, color: AppTheme.primaryColor, size: 20),
                          SizedBox(width: 8),
                          Text(
                            "Your VIP Referral Link",
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.darkTextPrimary),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => _copyToClipboard(referralLink, "Referral Link"),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.darkSurfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.darkBorderColor),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  referralLink,
                                  style: const TextStyle(
                                    color: AppTheme.primaryLight,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.copy_rounded, color: AppTheme.primaryColor, size: 20),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _shareWhatsApp(referralLink, referralCode),
                              icon: const Icon(Icons.share_rounded, size: 18),
                              label: const Text("WhatsApp", style: TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _shareTelegram(referralLink, referralCode),
                              icon: const Icon(Icons.send_rounded, size: 18),
                              label: const Text("Telegram", style: TextStyle(fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0088CC),
                                foregroundColor: Colors.white,
                                minimumSize: const Size(0, 48),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Card 2: Referral Code Card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration(),
                  child: InkWell(
                    onTap: () => _copyToClipboard(referralCode, "Referral Code"),
                    borderRadius: BorderRadius.circular(12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Agent Referral Code",
                              style: TextStyle(color: AppTheme.darkTextSecondary, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              referralCode,
                              style: const TextStyle(
                                color: AppTheme.darkTextPrimary,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            const Text(
                              "Tap to copy • Sellers enter during signup",
                              style: TextStyle(color: AppTheme.primaryLight, fontSize: 11),
                            ),
                          ],
                        ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.copy_rounded, color: AppTheme.primaryColor),
                          onPressed: () => _copyToClipboard(referralCode, "Referral Code"),
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Card 3: How It Works 3-Step Guide
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "How Partner Commission Works",
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.darkTextPrimary),
                      ),
                      const SizedBox(height: 16),
                      _buildStepItem(
                        step: "1",
                        title: "Share Your Link or Code",
                        desc: "Send your invite link to USDT sellers or give them your code $referralCode.",
                      ),
                      const SizedBox(height: 12),
                      _buildStepItem(
                        step: "2",
                        title: "Merchant Trades USDT",
                        desc: "Your referred sellers submit USDT deposit requests on the 777 Gateway.",
                      ),
                      const SizedBox(height: 12),
                      _buildStepItem(
                        step: "3",
                        title: "Earn Automatic ${commPercent.toStringAsFixed(2)}% Commission",
                        desc: "Upon deposit verification, your commission lands instantly in your wallet balance!",
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Card 4: 24/7 Agent Help Desk
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppTheme.cardDecoration(),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.info.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.support_agent_rounded, color: AppTheme.info, size: 24),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "24/7 Agent Help Desk",
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.darkTextPrimary),
                            ),
                            SizedBox(height: 2),
                            Text(
                              "Priority Telegram Support for Partner Agents",
                              style: TextStyle(fontSize: 12, color: AppTheme.darkTextSecondary),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filled(
                        icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 18),
                        onPressed: () {
                          final tgDesk = dashboardAsync.value?["support"]?["telegramAgent"]?.toString() ?? "G_777_agent_desk";
                          TelegramHelpDesk.launchDesk(
                            partnerName: partnerName,
                            referralCode: referralCode,
                            partnerEmail: partnerEmail,
                            telegramUsername: tgDesk,
                            context: context,
                          );
                        },
                        style: IconButton.styleFrom(backgroundColor: AppTheme.info),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepItem({
    required String step,
    required String title,
    required String desc,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.4)),
          ),
          alignment: Alignment.center,
          child: Text(
            step,
            style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.w900, fontSize: 13),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.darkTextPrimary),
              ),
              const SizedBox(height: 2),
              Text(
                desc,
                style: const TextStyle(fontSize: 12, color: AppTheme.darkTextSecondary, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBankDetailsForm(
    Map<String, dynamic> partner,
    Map<String, dynamic> bank,
    String partnerName,
    String referralCode,
    String partnerEmail,
  ) {
    if (!_isPopulated) {
      _isPopulated = true;
      if (_holderNameController.text.isEmpty) {
        _holderNameController.text = bank["accountHolderName"]?.toString() ?? partner["name"]?.toString() ?? "";
      }
      if (_bankNameController.text.isEmpty) {
        _bankNameController.text = bank["bankName"]?.toString() ?? "";
      }
      if (_accountNumberController.text.isEmpty) {
        final acc = bank["accountNumber"]?.toString() ?? "";
        _accountNumberController.text = acc;
        _confirmAccountNumberController.text = acc;
      }
      if (_ifscController.text.isEmpty) {
        _ifscController.text = bank["ifscCode"]?.toString() ?? "";
      }
      if (_upiController.text.isEmpty) {
        _upiController.text = bank["upiId"]?.toString() ?? "";
      }
    }

    final isOtherBank = _bankNameController.text == "Other Bank";

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Banner
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF9933), Color(0xFF138808)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF138808).withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.account_balance_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Bank Account Setup",
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkTextPrimary,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        "Enter your Indian bank details below to activate merchant onboarding and receive automated commission payouts.",
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.darkTextSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 2. Bank Details Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: AppTheme.cardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shield_rounded, color: AppTheme.primaryColor, size: 18),
                    SizedBox(width: 8),
                    Text(
                      "Payout Account Details",
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.darkTextPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Account Holder Name
                const Text(
                  "Account Holder Legal Name",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _holderNameController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Full name as in bank account",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.person_outline_rounded, color: AppTheme.primaryColor, size: 20),
                    filled: true,
                    fillColor: AppTheme.darkSurfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 14),

                // Bank Name Selector
                const Text(
                  "Bank Name",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _openBankSelector,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      color: AppTheme.darkSurfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.darkBorderColor),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.account_balance_outlined, color: AppTheme.primaryColor, size: 20),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _bankNameController.text.isEmpty ? "Tap to select your Bank" : _bankNameController.text,
                            style: TextStyle(
                              color: _bankNameController.text.isEmpty ? AppTheme.textMuted : Colors.white,
                              fontSize: 14,
                              fontWeight: _bankNameController.text.isEmpty ? FontWeight.normal : FontWeight.w600,
                            ),
                          ),
                        ),
                        const Icon(Icons.arrow_drop_down_rounded, color: AppTheme.textMuted, size: 24),
                      ],
                    ),
                  ),
                ),

                if (isOtherBank) ...[
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (val) => setState(() {}),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: "Enter full Bank Name",
                      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      filled: true,
                      fillColor: AppTheme.darkSurfaceElevated,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Bank Account Number
                const Text(
                  "Bank Account Number",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _accountNumberController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 1.1),
                  decoration: InputDecoration(
                    hintText: "e.g. 100234567890",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13, letterSpacing: 0),
                    prefixIcon: const Icon(Icons.numbers_rounded, color: AppTheme.primaryColor, size: 20),
                    filled: true,
                    fillColor: AppTheme.darkSurfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 14),

                // Confirm Account Number
                const Text(
                  "Confirm Bank Account Number",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _confirmAccountNumberController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  style: const TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 1.1),
                  decoration: InputDecoration(
                    hintText: "Re-enter Bank Account Number",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13, letterSpacing: 0),
                    prefixIcon: const Icon(Icons.check_rounded, color: AppTheme.primaryColor, size: 20),
                    filled: true,
                    fillColor: AppTheme.darkSurfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 14),

                // IFSC Code
                const Text(
                  "IFSC Code",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _ifscController,
                  textCapitalization: TextCapitalization.characters,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(11),
                    FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  ],
                  style: const TextStyle(color: Colors.white, fontSize: 14, letterSpacing: 1.2, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    hintText: "e.g. SBIN0001234",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13, letterSpacing: 0, fontWeight: FontWeight.normal),
                    prefixIcon: const Icon(Icons.tag_rounded, color: AppTheme.primaryColor, size: 20),
                    filled: true,
                    fillColor: AppTheme.darkSurfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 14),

                // UPI ID (Optional)
                const Text(
                  "UPI ID (Optional / Instant Fallback)",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.darkTextSecondary),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _upiController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "e.g. partner@upi / mobile@okaxis",
                    hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    prefixIcon: const Icon(Icons.qr_code_rounded, color: AppTheme.info, size: 20),
                    filled: true,
                    fillColor: AppTheme.darkSurfaceElevated,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.darkBorderColor)),
                    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5)),
                  ),
                ),
                const SizedBox(height: 20),

                // Security Badge
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_rounded, color: AppTheme.primaryLight, size: 18),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Bank details are securely encrypted. Commissions will be credited automatically to this account.",
                          style: TextStyle(fontSize: 11, color: AppTheme.darkTextSecondary, height: 1.3),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),

                // Submit Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _isSavingBank ? null : () => _saveDirectBankDetails(partner),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      disabledBackgroundColor: AppTheme.primaryColor.withValues(alpha: 0.6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 4,
                      shadowColor: AppTheme.primaryColor.withValues(alpha: 0.4),
                    ),
                    child: _isSavingBank
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                              ),
                              SizedBox(width: 12),
                              Text("Saving Bank Details...", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            ],
                          )
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline_rounded, size: 20),
                              SizedBox(width: 8),
                              Text("Save Bank Details & Unlock Onboard", style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // 3. Help Desk Button
          OutlinedButton.icon(
            onPressed: () {
              final tgDesk = partner["support"]?["telegramAgent"]?.toString() ?? "G_777_agent_desk";
              TelegramHelpDesk.launchDesk(
                partnerName: partnerName,
                referralCode: referralCode,
                partnerEmail: partnerEmail,
                telegramUsername: tgDesk,
                context: context,
              );
            },
            icon: const Icon(Icons.support_agent_rounded, size: 18, color: AppTheme.info),
            label: const Text("Need Help? Contact 24/7 Agent Desk"),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.darkTextSecondary,
              side: const BorderSide(color: AppTheme.darkBorderColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 120),
        ],
      ),
    );
  }
}
