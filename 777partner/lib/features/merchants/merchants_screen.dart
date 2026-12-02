import "package:flutter/material.dart";
import "package:flutter/services.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:url_launcher/url_launcher.dart";
import "../../core/theme/theme.dart";
import "../../core/widgets/live_refresh_button.dart";
import "../dashboard/partner_providers.dart";

class MerchantsScreen extends ConsumerStatefulWidget {
  const MerchantsScreen({super.key});

  @override
  ConsumerState<MerchantsScreen> createState() => _MerchantsScreenState();
}

class _MerchantsScreenState extends ConsumerState<MerchantsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _copyToClipboard(String text, String label) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.check_circle_rounded,
                color: Colors.black,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                "$label copied to clipboard!",
                style: const TextStyle(
                  color: Colors.black,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.mintGreen,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _openWhatsAppChat(String phone, String name) async {
    String clean = phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (clean.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("No valid phone number for this merchant"),
          ),
        );
      }
      return;
    }
    if (clean.length == 10) {
      clean = "91$clean";
    } else if (clean.length == 11 && clean.startsWith("0")) {
      clean = "91${clean.substring(1)}";
    }

    final msg =
        "Hello $name, I am your 777 Partner manager. How can I assist you with your USDT trades and deposits today?";
    final encoded = Uri.encodeComponent(msg);
    final nativeUri = Uri.parse("whatsapp://send?phone=$clean&text=$encoded");
    final httpsUri = Uri.parse("https://wa.me/$clean?text=$encoded");

    try {
      final launched = await launchUrl(
        nativeUri,
        mode: LaunchMode.externalNonBrowserApplication,
      );
      if (!launched) {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(httpsUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Could not open WhatsApp: $e")),
          );
        }
      }
    }
  }

  void _showRequestDeboardDialog(Map<String, dynamic> merchant) {
    final reasonController = TextEditingController();
    bool isSubmitting = false;
    final merchantName = merchant["name"]?.toString() ?? "Merchant";
    final merchantId = merchant["id"]?.toString() ?? merchant["_id"]?.toString() ?? "";

    showDialog(
      context: context,
      builder: (dialogCtx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: AppTheme.cardSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: AppTheme.borderSubtle),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.person_remove_rounded,
                      color: Color(0xFFEF4444),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      "Request Deboard",
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Submit a request to Admin to deboard $merchantName from your network.",
                    style: const TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: reasonController,
                    maxLines: 3,
                    style: const TextStyle(color: AppTheme.textPrimary, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: "Enter reason for deboarding (e.g. inactive merchant, requested by client, suspicious activity)...",
                      hintStyle: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
                      filled: true,
                      fillColor: AppTheme.cardElevated,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.borderSubtle),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.borderSubtle),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEF4444)),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(dialogCtx),
                  child: const Text(
                    "Cancel",
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final reason = reasonController.text.trim();
                          if (reason.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Please provide a reason for deboard request"),
                                backgroundColor: Color(0xFFEF4444),
                              ),
                            );
                            return;
                          }

                          final messenger = ScaffoldMessenger.of(context);
                          final nav = Navigator.of(dialogCtx);

                          setDialogState(() => isSubmitting = true);
                          final res = await ref.read(partnerActionServiceProvider).requestMerchantDeboard(
                            merchantId: merchantId,
                            reason: reason,
                          );

                          nav.pop();

                          if (res["success"] == true) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(res["message"] ?? "Deboard request submitted to Admin!"),
                                backgroundColor: AppTheme.mintGreen,
                              ),
                            );
                            ref.invalidate(partnerMerchantsProvider);
                          } else {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(res["error"] ?? "Failed to submit deboard request"),
                                backgroundColor: const Color(0xFFEF4444),
                              ),
                            );
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Submit Request"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showMerchantDetails(Map<String, dynamic> m) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        final name = m["name"]?.toString() ?? "Merchant";
        final email = m["email"]?.toString() ?? "";
        final phone = m["phone"]?.toString() ?? "";
        final rawCount =
            m["totalDepositsCount"] ??
            m["totalDeposits"] ??
            m["transactionsCount"] ??
            m["txCount"];
        final num usdtVol = (m["totalUsdtDeposited"] as num?) ?? 0;
        final int totalDeposits = (rawCount is num)
            ? rawCount.toInt()
            : (int.tryParse(rawCount?.toString() ?? "") ??
                  (usdtVol > 0 ? 1 : 0));
        final kyc = (m["kycStatus"]?.toString() ?? "pending").toLowerCase();
        final bool isKycComplete =
            (m["hasAccountDetails"] == true) ||
            (m["hasBankDetails"] == true) ||
            kyc == "completed" ||
            kyc == "complete" ||
            kyc == "verified";

        return Padding(
          padding: EdgeInsets.only(
            left: 24.0,
            right: 24.0,
            top: 24.0,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 28.0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.textMuted.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.appleBlue.withValues(alpha: 0.15),
                    child: Text(
                      name.isNotEmpty
                          ? name.substring(0, 1).toUpperCase()
                          : "M",
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: AppTheme.appleBlue,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          email,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isKycComplete
                                  ? AppTheme.mintGreen
                                  : AppTheme.warningOrange)
                              .withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color:
                            (isKycComplete
                                    ? AppTheme.mintGreen
                                    : AppTheme.warningOrange)
                                .withValues(alpha: 0.4),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      isKycComplete ? "KYC COMPLETE" : "KYC PENDING",
                      style: TextStyle(
                        color: isKycComplete
                            ? AppTheme.mintGreen
                            : AppTheme.warningOrange,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: AppTheme.cardDecoration(
                  bgColor: AppTheme.cardElevated,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Text(
                          "Deposited Volume",
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "$usdtVol USDT",
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Container(
                      width: 1,
                      height: 28,
                      color: AppTheme.borderSubtle,
                    ),
                    Column(
                      children: [
                        const Text(
                          "Transactions",
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "$totalDeposits tx",
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // KYC Account Details Status Notice Card
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color:
                      (isKycComplete
                              ? AppTheme.mintGreen
                              : AppTheme.warningOrange)
                          .withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        (isKycComplete
                                ? AppTheme.mintGreen
                                : AppTheme.warningOrange)
                            .withValues(alpha: 0.35),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      isKycComplete
                          ? Icons.verified_user_rounded
                          : Icons.pending_actions_rounded,
                      color: isKycComplete
                          ? AppTheme.mintGreen
                          : AppTheme.warningOrange,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isKycComplete
                                ? "KYC Complete • Payout Account Added"
                                : "KYC Pending • Payout Details Missing",
                            style: TextStyle(
                              color: isKycComplete
                                  ? AppTheme.mintGreen
                                  : AppTheme.warningOrange,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isKycComplete
                                ? "Merchant has linked Bank / UPI account details for withdrawals."
                                : "Merchant has not linked Bank / UPI account details yet.",
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.appleBlue.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.email_outlined,
                          size: 18,
                          color: AppTheme.appleBlue,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Email Address",
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: AppTheme.mintGreen,
                        ),
                        tooltip: "Copy Email",
                        onPressed: () => _copyToClipboard(email, "Email"),
                      ),
                    ],
                  ),
                ),
              ],
              if (phone.isNotEmpty) ...[
                const SizedBox(height: 10),
                // Phone number display
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.cardElevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.mintGreen.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.phone_android_rounded,
                          size: 18,
                          color: AppTheme.mintGreen,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Phone Number",
                              style: TextStyle(
                                color: AppTheme.textMuted,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              phone,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: AppTheme.mintGreen,
                        ),
                        tooltip: "Copy Phone",
                        onPressed: () => _copyToClipboard(phone, "Phone number"),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                // Full-width Official WhatsApp Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => _openWhatsAppChat(phone, name),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          "assets/whatsapp_logo.png",
                          width: 22,
                          height: 22,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          "Chat on WhatsApp",
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              // Deboard Status / Action Section
              if (m["isDeboardRequested"] == true)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.hourglass_top_rounded,
                        color: Color(0xFFEF4444),
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Deboard Request Pending",
                              style: TextStyle(
                                color: Color(0xFFEF4444),
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              m["deboardRequestReason"] != null &&
                                      m["deboardRequestReason"].toString().isNotEmpty
                                  ? "Reason: ${m["deboardRequestReason"]}"
                                  : "Waiting for Admin approval to deboard this merchant.",
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _showRequestDeboardDialog(m);
                    },
                    icon: const Icon(
                      Icons.person_remove_rounded,
                      color: Color(0xFFEF4444),
                      size: 18,
                    ),
                    label: const Text(
                      "Request Merchant Deboard",
                      style: TextStyle(
                        color: Color(0xFFEF4444),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final merchantsAsync = ref.watch(partnerMerchantsProvider);

    return Scaffold(
      backgroundColor: AppTheme.bgCanvas,
      appBar: AppBar(
        title: const Text("Merchants"),
        actions: [
          LiveRefreshButton(
            onRefresh: () async {
              ref.invalidate(partnerMerchantsProvider);
              await Future.delayed(const Duration(milliseconds: 300));
            },
            tooltip: "Refresh Merchants",
            color: AppTheme.mintGreen,
            successMessage: "Merchants List Synced ✅",
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // iOS Search Bar
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 18.0,
              vertical: 8.0,
            ),
            child: TextField(
              controller: _searchController,
              style: const TextStyle(color: AppTheme.textPrimary),
              decoration: InputDecoration(
                hintText: "Search referred merchants...",
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppTheme.textMuted,
                  size: 20,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
              onChanged: (val) =>
                  setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),

          Expanded(
            child: merchantsAsync.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppTheme.mintGreen),
              ),
              error: (err, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 48,
                        color: AppTheme.warningOrange.withValues(alpha: 0.8),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        "Unable to load merchants",
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Please check server connection or pull down to retry.",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppTheme.textSecondary.withValues(alpha: 0.7),
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: () =>
                            ref.invalidate(partnerMerchantsProvider),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text("Retry Now"),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.mintGreen,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              data: (merchants) {
                final filtered = merchants.where((m) {
                  if (m["role"] == "deboarded" || m["isDeboarded"] == true) return false;
                  final name = (m["name"] ?? "").toString().toLowerCase();
                  final email = (m["email"] ?? "").toString().toLowerCase();
                  return name.contains(_searchQuery) ||
                      email.contains(_searchQuery);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          size: 54,
                          color: AppTheme.textMuted.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "No merchants found",
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  color: AppTheme.mintGreen,
                  backgroundColor: AppTheme.cardSurface,
                  onRefresh: () async =>
                      ref.invalidate(partnerMerchantsProvider),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) {
                      final m = filtered[i];
                      final name = m["name"]?.toString() ?? "Merchant";
                      final email = m["email"]?.toString() ?? "";
                      final rawCount =
                          m["totalDepositsCount"] ??
                          m["totalDeposits"] ??
                          m["transactionsCount"] ??
                          m["txCount"];
                      final num usdtVol =
                          (m["totalUsdtDeposited"] as num?) ?? 0;
                      final int totalDeposits = (rawCount is num)
                          ? rawCount.toInt()
                          : (int.tryParse(rawCount?.toString() ?? "") ??
                                (usdtVol > 0 ? 1 : 0));
                      final dateStr = m["createdAt"] != null
                          ? m["createdAt"].toString().split("T").first
                          : "";
                      final kyc = (m["kycStatus"]?.toString() ?? "pending")
                          .toLowerCase();
                      final bool isKycComplete =
                          (m["hasAccountDetails"] == true) ||
                          (m["hasBankDetails"] == true) ||
                          kyc == "completed" ||
                          kyc == "complete" ||
                          kyc == "verified";

                      return InkWell(
                        onTap: () => _showMerchantDetails(m),
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: AppTheme.cardDecoration(),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: AppTheme.cardElevated,
                                child: Text(
                                  name.isNotEmpty
                                      ? name.substring(0, 1).toUpperCase()
                                      : "M",
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: AppTheme.textPrimary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color:
                                                (isKycComplete
                                                        ? AppTheme.mintGreen
                                                        : AppTheme
                                                              .warningOrange)
                                                    .withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            isKycComplete
                                                ? "KYC Complete"
                                                : "KYC Pending",
                                            style: TextStyle(
                                              color: isKycComplete
                                                  ? AppTheme.mintGreen
                                                  : AppTheme.warningOrange,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 9,
                                            ),
                                          ),
                                        ),
                                        if (m["isDeboardRequested"] == true) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFEF4444)
                                                  .withValues(alpha: 0.15),
                                              borderRadius: BorderRadius.circular(
                                                4,
                                              ),
                                              border: Border.all(
                                                color: const Color(0xFFEF4444)
                                                    .withValues(alpha: 0.4),
                                                width: 0.8,
                                              ),
                                            ),
                                            child: const Text(
                                              "Deboard Pending",
                                              style: TextStyle(
                                                color: Color(0xFFEF4444),
                                                fontWeight: FontWeight.bold,
                                                fontSize: 9,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        color: AppTheme.textMuted,
                                        fontSize: 12,
                                      ),
                                    ),
                                    if (dateStr.isNotEmpty)
                                      Text(
                                        "Joined $dateStr",
                                        style: const TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 10,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "$usdtVol USDT",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "$totalDeposits deposits",
                                    style: const TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 10),
                              const Icon(
                                Icons.chevron_right,
                                size: 18,
                                color: AppTheme.textMuted,
                              ),
                            ],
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
}
