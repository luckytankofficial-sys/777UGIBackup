import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme_provider.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../auth/auth_provider.dart';
import '../home/rate_provider.dart';
import 'locale_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {

  Future<void> _launchTelegram() async {
    final settings = ref.read(rateSettingsProvider);
    var handle = settings.supportTelegramSeller.trim();
    if (handle.startsWith('https://t.me/')) handle = handle.replaceFirst('https://t.me/', '');
    if (handle.startsWith('http://t.me/')) handle = handle.replaceFirst('http://t.me/', '');
    if (handle.startsWith('@')) handle = handle.substring(1);
    if (handle.contains('?')) handle = handle.split('?').first;
    handle = handle.replaceAll('/', '').trim();
    if (handle.isEmpty) handle = 'HelpDesk_777';

    final nativeUri = Uri.parse('tg://resolve?domain=$handle');
    final webUri = Uri.parse('https://t.me/$handle');

    try {
      final launched = await launchUrl(nativeUri, mode: LaunchMode.externalNonBrowserApplication);
      if (!launched) {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      try {
        await launchUrl(webUri, mode: LaunchMode.externalApplication);
      } catch (e) {
        if (mounted) {
          Clipboard.setData(ClipboardData(text: '@$handle'));
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Support handle @$handle copied to clipboard!'),
              backgroundColor: const Color(0xFF138808),
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = ref.watch(authProvider).user;
    final locale = ref.watch(localeProvider);
    final isHindi = locale.languageCode == 'hi';
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;

    return AppScaffold(
      appBar: AppBar(
        title: Text(isHindi ? 'प्रोफ़ाइल' : 'Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          children: [
            // User Header
            Center(
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: theme.colorScheme.primary, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 50,
                          backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                          child: Icon(Icons.person_rounded, size: 60, color: theme.colorScheme.primary),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: theme.scaffoldBackgroundColor, width: 2),
                          ),
                          child: const Icon(Icons.verified_rounded, size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    user?.name ?? 'Gateway Merchant',
                    style: theme.textTheme.headlineMedium,
                  ),
                  Text(
                    user?.email ?? 'email@example.com',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      isHindi ? 'सत्यापित मर्चेंट' : 'ACTIVE MERCHANT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: theme.colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => context.push('/account-details'),
                      borderRadius: BorderRadius.circular(20),
                      splashColor: theme.colorScheme.primary.withValues(alpha: 0.25),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.5)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_note_rounded, size: 16, color: theme.colorScheme.primary),
                            const SizedBox(width: 6),
                            Text(
                              isHindi ? 'खाता विवरण देखें व बदलें' : 'View & Edit Account Details',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // Settings List
            Card(
              child: Column(
                children: [
                  _buildSettingTile(
                    context,
                    icon: Icons.manage_accounts_rounded,
                    title: isHindi ? 'खाता विवरण' : 'Account Details',
                    subtitle: isHindi
                        ? 'नाम, फ़ोन, सुरक्षा व बैंक विवरण देखें और बदलें'
                        : 'View & change personal, security and bank details',
                    onTap: () => context.push('/account-details'),
                  ),
                  const Divider(indent: 56),
                  _buildSettingTile(
                    context,
                    icon: Icons.account_balance_rounded,
                    title: isHindi ? 'भुगतान विधि' : 'Payout Method',
                    subtitle: isHindi ? 'बैंक और UPI विवरण' : 'Bank & UPI details',
                    onTap: () => context.push('/bank-details'),
                  ),
                  const Divider(indent: 56),
                  _buildSettingTile(
                    context,
                    icon: Icons.lock_reset_rounded,
                    title: isHindi ? 'पासवर्ड बदलें' : 'Change Password',
                    subtitle: isHindi ? 'लॉगिन पासवर्ड बदलें व सुरक्षित रखें' : 'Update login password & security',
                    onTap: () => context.push('/account-details?expandPassword=true'),
                  ),
                  const Divider(indent: 56),
                  _buildSettingTile(
                    context,
                    icon: Icons.translate_rounded,
                    title: isHindi ? 'भाषा (Language)' : 'Language',
                    subtitle: isHindi ? 'वर्तमान भाषा: हिंदी' : 'Current Language: English',
                    onTap: () => ref.read(localeProvider.notifier).toggleLocale(),
                    trailing: _buildLanguageToggle(context, isHindi),
                  ),
                  const Divider(indent: 56),
                  _buildSettingTile(
                    context,
                    icon: isDarkMode ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    title: isHindi ? 'डार्क थीम' : 'Dark Theme',
                    subtitle: isDarkMode ? 'Dark mode ON' : 'Light mode ON',
                    onTap: () => ref.read(themeModeProvider.notifier).toggleTheme(),
                    trailing: IgnorePointer(
                      child: Switch(
                        value: isDarkMode,
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                  const Divider(indent: 56),
                  _buildSettingTile(
                    context,
                    icon: Icons.support_agent_rounded,
                    title: isHindi ? 'सहायता' : 'Support',
                    subtitle: isHindi ? 'टेलीग्राम सहायता' : 'Telegram Chat',
                    onTap: _launchTelegram,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await ref.read(authProvider.notifier).logout();
                  if (context.mounted) context.go('/login');
                },
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: Text(
                  isHindi ? 'लॉग आउट' : 'Sign Out',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(color: theme.colorScheme.error.withValues(alpha: 0.6)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'App Version: 9.1.6 (Production)',
              style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageToggle(BuildContext context, bool isHindi) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primary.withValues(alpha: 0.35), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: !isHindi ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'EN',
              style: TextStyle(
                fontSize: 11,
                fontWeight: !isHindi ? FontWeight.w900 : FontWeight.w600,
                color: !isHindi ? Colors.black : Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 2),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isHindi ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'हिं',
              style: TextStyle(
                fontSize: 11,
                fontWeight: isHindi ? FontWeight.w900 : FontWeight.w600,
                color: isHindi ? Colors.black : Colors.grey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        splashColor: theme.colorScheme.primary.withValues(alpha: 0.12),
        hoverColor: theme.colorScheme.primary.withValues(alpha: 0.05),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: theme.colorScheme.primary, size: 20),
        ),
        title: Text(title, style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(fontSize: 11)),
        trailing: trailing ?? const Icon(Icons.chevron_right_rounded, size: 20),
      ),
    );
  }
}

