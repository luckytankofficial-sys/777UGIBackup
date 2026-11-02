import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_theme.dart';

class GuestLinkDialog extends StatefulWidget {
  final Map<String, dynamic> roomData;

  const GuestLinkDialog({super.key, required this.roomData});

  static Future<void> show(BuildContext context, Map<String, dynamic> roomData) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => GuestLinkDialog(roomData: roomData),
    );
  }

  @override
  State<GuestLinkDialog> createState() => _GuestLinkDialogState();
}

class _GuestLinkDialogState extends State<GuestLinkDialog> {
  bool _copied = false;

  String get guestLink => widget.roomData['guestLink']?.toString() ?? '';
  String get roomId => widget.roomData['roomId']?.toString() ?? '';

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: guestLink));
    setState(() => _copied = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Customer Call Link copied to clipboard!'),
        backgroundColor: AppTheme.primaryColor,
        duration: Duration(seconds: 2),
      ),
    );
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  void _shareViaWhatsApp() async {
    final text = Uri.encodeComponent(
      'Hello! Please join our 777 secure voice/video call session directly on your browser without any app install or signup:\n\n$guestLink\n\nRoom ID: $roomId',
    );
    final waUrl = Uri.parse('whatsapp://send?text=$text');
    final webWaUrl = Uri.parse('https://api.whatsapp.com/send?text=$text');

    if (await canLaunchUrl(waUrl)) {
      await launchUrl(waUrl);
    } else if (await canLaunchUrl(webWaUrl)) {
      await launchUrl(webWaUrl, mode: LaunchMode.externalApplication);
    }
  }

  void _openInBrowser() async {
    final uri = Uri.parse(guestLink);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.link_rounded, color: AppTheme.primaryColor, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer Call Link',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Zero-Login Browser Connection',
                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Benefit pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.flash_on_rounded, color: Colors.amber, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Customer requires NO login, NO signup, and NO app download to connect.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Link Container
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.surfaceElevated,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'SHAREABLE ROOM URL',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                      color: AppTheme.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    guestLink,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Copy Link Button
            ElevatedButton.icon(
              onPressed: _copyToClipboard,
              icon: Icon(_copied ? Icons.check_circle_rounded : Icons.copy_rounded, size: 18),
              label: Text(_copied ? 'LINK COPIED!' : 'COPY MEETING LINK'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _copied ? AppTheme.primaryDark : AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 10),

            // Share via WhatsApp
            OutlinedButton.icon(
              onPressed: _shareViaWhatsApp,
              icon: const Icon(Icons.send_rounded, size: 18, color: Color(0xFF25D366)),
              label: Text(
                'Share on WhatsApp',
                style: TextStyle(
                  color: AppTheme.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
                side: BorderSide(color: AppTheme.borderColor),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 8),

            // Test in Browser
            TextButton(
              onPressed: _openInBrowser,
              child: Text(
                'Test / Preview in Browser',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

