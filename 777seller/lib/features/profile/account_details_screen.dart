import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/user_model.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../auth/auth_provider.dart';
import '../bank_details/bank_provider.dart';
import 'locale_provider.dart';

class AccountDetailsScreen extends ConsumerStatefulWidget {
  final bool expandPassword;
  const AccountDetailsScreen({super.key, this.expandPassword = false});

  @override
  ConsumerState<AccountDetailsScreen> createState() => _AccountDetailsScreenState();
}

class _AccountDetailsScreenState extends ConsumerState<AccountDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _profileFormKey = GlobalKey<FormState>();

  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;
  late TextEditingController _currentPasswordController;
  late TextEditingController _newPasswordController;
  late TextEditingController _confirmPasswordController;

  bool _changePasswordEnabled = false;
  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _changePasswordEnabled = widget.expandPassword;

    final user = ref.read(authProvider).user;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _savePersonalDetails(bool isHindi) async {
    if (!_profileFormKey.currentState!.validate()) return;

    if (_changePasswordEnabled) {
      if (_newPasswordController.text != _confirmPasswordController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.redAccent,
            content: Text(isHindi
                ? 'नया पासवर्ड और पुष्टि पासवर्ड मेल नहीं खा रहे हैं'
                : 'New password and confirm password do not match'),
          ),
        );
        return;
      }
    }

    setState(() => _isSaving = true);

    final success = await ref.read(authProvider.notifier).updateProfile(
          name: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
          email: _emailController.text.trim(),
          password: _changePasswordEnabled ? _newPasswordController.text.trim() : null,
          currentPassword: _changePasswordEnabled && _currentPasswordController.text.isNotEmpty
              ? _currentPasswordController.text.trim()
              : null,
        );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF00E676),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.black, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isHindi
                      ? 'खाता विवरण सफलतापूर्वक अपडेट हो गया!'
                      : 'Account details updated successfully!',
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      );
      if (_changePasswordEnabled) {
        setState(() {
          _changePasswordEnabled = false;
          _currentPasswordController.clear();
          _newPasswordController.clear();
          _confirmPasswordController.clear();
        });
      }
    } else {
      final errorMsg = ref.read(authProvider).error ??
          (isHindi ? 'विवरण अपडेट करने में विफल' : 'Failed to update details');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          content: Text(errorMsg),
        ),
      );
    }
  }

  void _copyToClipboard(String text, String label, bool isHindi) {
    if (text.isEmpty) return;
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(isHindi ? '$label कॉपी हो गया' : '$label copied to clipboard'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).user;
    final locale = ref.watch(localeProvider);
    final isHindi = locale.languageCode == 'hi';
    final bankState = ref.watch(bankDetailsNotifierProvider);

    final merchantCode = user != null && user.id.isNotEmpty
        ? 'MER-${user.id.length >= 4 ? user.id.substring(user.id.length - 4).toUpperCase() : user.id.toUpperCase()}'
        : 'MER-777';

    return AppScaffold(
      appBar: AppBar(
        title: Text(isHindi ? 'खाता विवरण' : 'Account Details'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: theme.colorScheme.primary,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          indicatorWeight: 3,
          tabs: [
            Tab(
              icon: const Icon(Icons.person_rounded, size: 20),
              text: isHindi ? 'व्यक्तिगत खाता' : 'Personal Details',
            ),
            Tab(
              icon: const Icon(Icons.account_balance_rounded, size: 20),
              text: isHindi ? 'बैंक व भुगतान' : 'Bank & Payout',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Top Merchant Identity Summary
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary.withValues(alpha: 0.15),
                  theme.colorScheme.surface,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.3),
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.2),
                  child: Icon(Icons.shield_rounded, size: 32, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              user?.name.isNotEmpty == true ? user!.name : 'Merchant',
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.verified_rounded, size: 16, color: theme.colorScheme.primary),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              merchantCode,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            user?.role.toUpperCase() ?? 'SELLER',
                            style: theme.textTheme.bodySmall?.copyWith(fontSize: 10, letterSpacing: 1),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tab Views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                // 1. Personal & Security Details Tab
                _buildPersonalDetailsTab(context, theme, user, isHindi),

                // 2. Bank & Payout Details Tab
                _buildBankDetailsTab(context, theme, bankState, isHindi),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPersonalDetailsTab(
    BuildContext context,
    ThemeData theme,
    UserModel? user,
    bool isHindi,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Form(
        key: _profileFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isHindi ? 'खाता विवरण संपादित करें' : 'Edit Account Information',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              isHindi
                  ? 'अपना नाम, फोन नंबर और सुरक्षा पासवर्ड यहाँ बदलें।'
                  : 'Update your display name, contact phone, and account security.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),

            // Full Name Field
            _buildTextField(
              controller: _nameController,
              label: isHindi ? 'पूरा नाम (Full Name)' : 'Full Name',
              hint: isHindi ? 'अपना नाम दर्ज करें' : 'Enter your name',
              icon: Icons.person_outline_rounded,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return isHindi ? 'नाम दर्ज करना आवश्यक है' : 'Name is required';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Phone Field
            _buildTextField(
              controller: _phoneController,
              label: isHindi ? 'मोबाइल नंबर (Phone)' : 'Mobile Phone',
              hint: '9876543210',
              icon: Icons.phone_android_rounded,
              keyboardType: TextInputType.phone,
              prefixText: '+91 ',
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return isHindi ? 'फ़ोन नंबर आवश्यक है' : 'Phone number is required';
                }
                if (val.trim().length < 10) {
                  return isHindi ? 'मान्य 10 अंकों का नंबर दर्ज करें' : 'Enter valid 10-digit number';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // Email Field
            _buildTextField(
              controller: _emailController,
              label: isHindi ? 'ईमेल आईडी (Email)' : 'Email Address',
              hint: 'merchant@example.com',
              icon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return isHindi ? 'ईमेल आवश्यक है' : 'Email is required';
                }
                if (!val.contains('@') || !val.contains('.')) {
                  return isHindi ? 'मान्य ईमेल पता दर्ज करें' : 'Enter a valid email address';
                }
                return null;
              },
            ),
            const SizedBox(height: 20),

            // Security & Password Toggle Card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() => _changePasswordEnabled = !_changePasswordEnabled);
                        },
                        borderRadius: BorderRadius.circular(10),
                        splashColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.lock_reset_rounded, color: theme.colorScheme.primary, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        isHindi ? 'पासवर्ड बदलें' : 'Change Password',
                                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        _changePasswordEnabled
                                            ? (isHindi ? 'नया पासवर्ड दर्ज करें' : 'Enter your new credentials')
                                            : (isHindi ? 'पासवर्ड बदलने के लिए टैप करें' : 'Tap to change password'),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: _changePasswordEnabled ? theme.colorScheme.primary : Colors.grey,
                                          fontWeight: _changePasswordEnabled ? FontWeight.w600 : FontWeight.normal,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: _changePasswordEnabled
                                          ? theme.colorScheme.primary.withValues(alpha: 0.15)
                                          : (theme.brightness == Brightness.dark
                                              ? Colors.white.withValues(alpha: 0.06)
                                              : Colors.black.withValues(alpha: 0.05)),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: _changePasswordEnabled
                                            ? theme.colorScheme.primary.withValues(alpha: 0.4)
                                            : Colors.transparent,
                                      ),
                                    ),
                                    child: Text(
                                      _changePasswordEnabled
                                          ? (isHindi ? 'खुला है' : 'OPEN')
                                          : (isHindi ? 'बदलें' : 'EDIT'),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w900,
                                        color: _changePasswordEnabled ? theme.colorScheme.primary : Colors.grey,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  AnimatedRotation(
                                    turns: _changePasswordEnabled ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 200),
                                    child: Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: _changePasswordEnabled ? theme.colorScheme.primary : Colors.grey,
                                      size: 24,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_changePasswordEnabled) ...[
                      const Divider(height: 24),
                      _buildTextField(
                        controller: _currentPasswordController,
                        label: isHindi ? 'वर्तमान पासवर्ड' : 'Current Password',
                        hint: '••••••••',
                        icon: Icons.lock_outline_rounded,
                        obscureText: _obscureCurrentPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureCurrentPassword ? Icons.visibility_off : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureCurrentPassword = !_obscureCurrentPassword),
                        ),
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _newPasswordController,
                        label: isHindi ? 'नया पासवर्ड' : 'New Password',
                        hint: '••••••••',
                        icon: Icons.vpn_key_rounded,
                        obscureText: _obscureNewPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNewPassword ? Icons.visibility_off : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                        ),
                        validator: (val) {
                          if (_changePasswordEnabled && (val == null || val.length < 4)) {
                            return isHindi ? 'न्यूनतम 4 अक्षर आवश्यक हैं' : 'Minimum 4 characters required';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _buildTextField(
                        controller: _confirmPasswordController,
                        label: isHindi ? 'नए पासवर्ड की पुष्टि करें' : 'Confirm New Password',
                        hint: '••••••••',
                        icon: Icons.vpn_key_outlined,
                        obscureText: _obscureConfirmPassword,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                            size: 20,
                          ),
                          onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                        ),
                        validator: (val) {
                          if (_changePasswordEnabled && val != _newPasswordController.text) {
                            return isHindi ? 'पासवर्ड मेल नहीं खा रहे हैं' : 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                onPressed: _isSaving ? null : () => _savePersonalDetails(isHindi),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                      )
                    : const Icon(Icons.check_circle_outline_rounded, size: 20),
                label: Text(
                  _isSaving
                      ? (isHindi ? 'सहेज रहे हैं...' : 'Saving...')
                      : (isHindi ? 'खाता विवरण सहेजें (Save Changes)' : 'Save Account Details'),
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildBankDetailsTab(
    BuildContext context,
    ThemeData theme,
    BankDetailsState bankState,
    bool isHindi,
  ) {
    final hasBank = bankState.accountNumber.isNotEmpty;
    final hasUpi = bankState.upiId.isNotEmpty;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isHindi ? 'पंजीकृत बैंक व UPI विवरण' : 'Registered Payout Account',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isHindi
                        ? 'USDT बिक्री का भुगतान इसी खाते में किया जाता है।'
                        : 'Your INR payouts are transferred to these credentials.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Bank Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: hasBank ? theme.colorScheme.primary.withValues(alpha: 0.4) : theme.dividerColor,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(Icons.account_balance_rounded, color: theme.colorScheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHindi ? 'बैंक खाता विवरण' : 'Bank Account Details',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              hasBank
                                  ? (bankState.bankName.isNotEmpty ? bankState.bankName : 'Direct Transfer')
                                  : (isHindi ? 'कोई बैंक खाता नहीं जुड़ा है' : 'No bank account linked'),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (hasBank)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF00E676).withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'ACTIVE',
                            style: TextStyle(
                              color: Color(0xFF00E676),
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    label: isHindi ? 'खाता धारक (Holder)' : 'Account Holder',
                    value: bankState.accountHolderName.isNotEmpty ? bankState.accountHolderName : '—',
                    onCopy: () => _copyToClipboard(bankState.accountHolderName, 'Holder Name', isHindi),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    label: isHindi ? 'खाता संख्या (A/C No.)' : 'Account Number',
                    value: bankState.accountNumber.isNotEmpty ? bankState.accountNumber : '—',
                    isMono: true,
                    onCopy: () => _copyToClipboard(bankState.accountNumber, 'Account Number', isHindi),
                  ),
                  const SizedBox(height: 12),
                  _buildDetailRow(
                    label: isHindi ? 'IFSC कोड' : 'IFSC Code',
                    value: bankState.ifscCode.isNotEmpty ? bankState.ifscCode : '—',
                    isMono: true,
                    onCopy: () => _copyToClipboard(bankState.ifscCode, 'IFSC Code', isHindi),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // UPI Card
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: hasUpi ? theme.colorScheme.primary.withValues(alpha: 0.4) : theme.dividerColor,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.qr_code_2_rounded, color: Colors.deepPurpleAccent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHindi ? 'UPI आईडी विवरण' : 'Instant UPI ID',
                              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              hasUpi
                                  ? (isHindi ? 'त्वरित भुगतान उपलब्ध' : 'Direct UPI Payouts')
                                  : (isHindi ? 'कोई UPI आईडी नहीं है' : 'No UPI ID registered'),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      if (hasUpi)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.deepPurpleAccent.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            'UPI READY',
                            style: TextStyle(
                              color: Colors.deepPurpleAccent,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Divider(height: 24),
                  _buildDetailRow(
                    label: 'UPI VPA ID',
                    value: bankState.upiId.isNotEmpty ? bankState.upiId : '—',
                    isMono: true,
                    onCopy: () => _copyToClipboard(bankState.upiId, 'UPI ID', isHindi),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Action Button to Modify Bank Details
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                context.push('/bank-details');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.edit_note_rounded, size: 22),
              label: Text(
                isHindi
                    ? 'बैंक / UPI विवरण बदलें (Edit Bank Details)'
                    : 'Change Bank / UPI Details',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required String label,
    required String value,
    bool isMono = false,
    VoidCallback? onCopy,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Colors.grey)),
        Row(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFamily: isMono ? 'monospace' : null,
              ),
            ),
            if (onCopy != null && value != '—') ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onCopy,
                child: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF00E676)),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, size: 20),
        prefixText: prefixText,
        suffixIcon: suffixIcon,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
      ),
    );
  }
}
