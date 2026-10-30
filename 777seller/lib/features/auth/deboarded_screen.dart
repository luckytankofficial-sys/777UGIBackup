import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/theme.dart';
import '../home/rate_provider.dart';
import 'auth_provider.dart';

class DeboardedScreen extends ConsumerWidget {
  const DeboardedScreen({super.key});

  static const String defaultTelegramUrl = 'https://t.me/HelpDesk_777';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final String customMessage = authState.deboardedMessage ??
        'You have been deboarded from the system.\nPlease contact customer support for more assistance.';

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppTheme.darkBackgroundColor,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28.0, vertical: 24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // 1. Red Stamp Effect (Angled Official Demoted Stamp)
                  Transform.rotate(
                    angle: -0.10, // ~6 degrees tilt
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.12),
                        border: Border.all(
                          color: const Color(0xFFEF4444),
                          width: 2.8,
                        ),
                        borderRadius: BorderRadius.circular(6),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.3),
                            blurRadius: 16,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: const Text(
                        '★ DEMOTED / DEBOARDED ★',
                        style: TextStyle(
                          color: Color(0xFFEF4444),
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 2.2,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 2. Glowing Revoked Icon
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.red.withValues(alpha: 0.12),
                      border: Border.all(
                        color: const Color(0xFFEF4444).withValues(alpha: 0.5),
                        width: 2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.red.withValues(alpha: 0.25),
                          blurRadius: 30,
                          spreadRadius: 4,
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.block_rounded,
                        size: 52,
                        color: Color(0xFFEF4444),
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 3. Primary Title
                  const Text(
                    'You Have Been Deboarded From The System',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                      letterSpacing: -0.5,
                      height: 1.3,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // 4. Subtitle
                  Text(
                    customMessage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14.5,
                      color: Colors.white70,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // 5. Account Details Warning Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF161922),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: Colors.red.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.security_rounded,
                              size: 18,
                              color: Color(0xFFEF4444),
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Administrative Access Notice',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                          ],
                        ),
                        const Divider(color: Colors.white12, height: 20),
                        _buildInfoRow(
                          'Merchant Account',
                          authState.user?.name ?? authState.user?.email ?? 'Seller ID',
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                          'Access Status',
                          'Permanently Terminated',
                          valueColor: const Color(0xFFEF4444),
                        ),
                        const SizedBox(height: 8),
                        _buildInfoRow(
                          'Active Session',
                          'Logged Out & Revoked',
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // 6. Action Button: Contact Customer Support
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () async {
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
                          if (!launched) await launchUrl(webUri, mode: LaunchMode.externalApplication);
                        } catch (_) {
                          try {
                            await launchUrl(webUri, mode: LaunchMode.externalApplication);
                          } catch (_) {}
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0088CC),
                        foregroundColor: Colors.white,
                        elevation: 4,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.support_agent_rounded, size: 22),
                      label: const Text(
                        'Contact Customer Support',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // 7. Secondary Button: Return to Login Screen
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: () async {
                        await ref.read(authProvider.notifier).logout();
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text(
                        'Log Out & Exit',
                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                      ),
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

  Widget _buildInfoRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12.5, color: Colors.white54),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor ?? Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
