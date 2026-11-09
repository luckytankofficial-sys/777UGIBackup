import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/services/local_chat_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/call_provider.dart';
import '../../providers/messenger_provider.dart';
import '../call/call_screen.dart';
import '../call/guest_link_dialog.dart';

class CallsScreen extends ConsumerStatefulWidget {
  const CallsScreen({super.key});

  @override
  ConsumerState<CallsScreen> createState() => _CallsScreenState();
}

class _CallsScreenState extends ConsumerState<CallsScreen> {
  bool _creatingRoom = false;
  List<CallLogModel> _callLogs = [];
  bool _loadingLogs = true;

  @override
  void initState() {
    super.initState();
    _loadCallLogs();
  }

  Future<void> _loadCallLogs() async {
    final logs = await LocalChatStorage.getCallLogs();
    if (mounted) {
      setState(() {
        _callLogs = logs;
        _loadingLogs = false;
      });
    }
  }

  void _handleCreateCustomerLink() async {
    setState(() => _creatingRoom = true);
    final room = await ref.read(messengerProvider.notifier).createGuestCallRoom();
    setState(() => _creatingRoom = false);

    if (room != null && mounted) {
      GuestLinkDialog.show(context, room);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to generate customer meeting link. Try again.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _redial(CallLogModel log) async {
    if (log.remoteId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to redial: Missing contact ID.')),
      );
      return;
    }

    await ref.read(callProvider.notifier).startOutgoingCall(
      receiverId: log.remoteId,
      receiverName: log.remoteName,
      callType: log.callType,
    );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (ctx) => const CallScreen()),
      ).then((_) => _loadCallLogs());
    }
  }

  String _formatTimestamp(DateTime time) {
    final now = DateTime.now();
    final difference = now.difference(time);

    if (difference.inDays == 0 && now.day == time.day) {
      return 'Today, ${DateFormat('hh:mm a').format(time)}';
    } else if (difference.inDays == 1 || (difference.inDays == 0 && now.day != time.day)) {
      return 'Yesterday, ${DateFormat('hh:mm a').format(time)}';
    } else {
      return DateFormat('MMM dd, hh:mm a').format(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadCallLogs,
      color: AppTheme.primaryColor,
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        children: [
          // 1. Customer Web Call Generator Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppTheme.primaryDark,
                  AppTheme.primaryColor.withValues(alpha: 0.85),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.public_rounded, color: Colors.white, size: 24),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customer Web Call Link',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Zero-Login Browser Connection',
                            style: TextStyle(color: Colors.white70, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Generate an instant meeting link for any customer or merchant. They can join directly on their mobile or PC browser with zero app download, zero login, and zero signup.',
                  style: TextStyle(color: Colors.white, fontSize: 13, height: 1.35),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _creatingRoom ? null : _handleCreateCustomerLink,
                  icon: _creatingRoom
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryDark),
                        )
                      : const Icon(Icons.add_link_rounded, size: 20, color: AppTheme.primaryDark),
                  label: Text(
                    _creatingRoom ? 'GENERATING LINK...' : 'CREATE CUSTOMER CALL LINK',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryDark,
                      letterSpacing: 0.5,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // 2. Call Logs Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'RECENT CALLS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppTheme.textMuted,
                  ),
                ),
                Text(
                  'End-to-End Encrypted',
                  style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 3. Dynamic Real Call Logs
          if (_loadingLogs)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
              ),
            )
          else if (_callLogs.isEmpty)
            Container(
              margin: const EdgeInsets.symmetric(vertical: 16),
              padding: const EdgeInsets.all(28),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: Column(
                children: [
                  Icon(Icons.phone_in_talk_outlined, size: 44, color: AppTheme.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    'No recent calls yet',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Call any verified 777 partner from your connections or generate a customer link above.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppTheme.textMuted, height: 1.3),
                  ),
                ],
              ),
            )
          else
            ..._callLogs.map((log) {
              final isVideo = log.callType != 'audio';
              return _buildCallLogItem(
                name: log.remoteName,
                time: _formatTimestamp(log.timestamp),
                isVideo: isVideo,
                isIncoming: log.isIncoming,
                status: log.status,
                onRedial: () => _redial(log),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildCallLogItem({
    required String name,
    required String time,
    required bool isVideo,
    required bool isIncoming,
    required String status,
    required VoidCallback onRedial,
  }) {
    final isMissed = status.toLowerCase().contains('missed') || status.toLowerCase().contains('declined');

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isMissed
                ? Colors.redAccent.withValues(alpha: 0.12)
                : AppTheme.primaryColor.withValues(alpha: 0.12),
            child: Icon(
              isVideo ? Icons.videocam_rounded : Icons.call_rounded,
              color: isMissed ? Colors.redAccent : AppTheme.primaryColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isMissed ? Colors.redAccent : AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Icon(
                      isIncoming ? Icons.call_received_rounded : Icons.call_made_rounded,
                      size: 13,
                      color: isMissed
                          ? Colors.redAccent
                          : (isIncoming ? Colors.greenAccent : AppTheme.primaryLight),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        '$status • $time',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              isVideo ? Icons.videocam_outlined : Icons.call_outlined,
              color: AppTheme.primaryColor,
              size: 22,
            ),
            tooltip: isVideo ? 'Video Call' : 'Voice Call',
            onPressed: onRedial,
          ),
        ],
      ),
    );
  }
}
