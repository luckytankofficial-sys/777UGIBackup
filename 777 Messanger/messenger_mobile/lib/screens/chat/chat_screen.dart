import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/conversation_model.dart';
import '../../models/message_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../../providers/messenger_provider.dart';
import '../call/call_screen.dart';

class ChatScreen extends ConsumerStatefulWidget {
  final ConversationModel conversation;

  const ChatScreen({super.key, required this.conversation});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(messengerProvider.notifier).fetchMessages(widget.conversation.id);
    });
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _handleSendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    ref.read(messengerProvider.notifier).sendMessage(
      conversationId: widget.conversation.id,
      content: text,
    );

    _msgController.clear();
    Future.delayed(const Duration(milliseconds: 100), _scrollToBottom);
  }

  void _startCall(String callType) async {
    final other = widget.conversation.otherParticipant;
    final targetId = other?['id']?.toString() ?? '';
    final targetName = other?['name']?.toString() ?? widget.conversation.title;

    if (targetId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cannot call system desks directly.')),
      );
      return;
    }

    await ref.read(callProvider.notifier).startOutgoingCall(
      receiverId: targetId,
      receiverName: targetName,
      callType: callType,
    );

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (ctx) => const CallScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final messengerState = ref.watch(messengerProvider);
    final myId = ref.watch(authProvider).agent?.id ?? '';
    final messages = messengerState.messagesByConv[widget.conversation.id] ?? [];
    final isDesk = widget.conversation.isSystem;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.surfaceColor,
        elevation: 0.5,
        leadingWidth: 32,
        titleSpacing: 0,
        title: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 19,
              backgroundColor: widget.conversation.isAdminDesk
                  ? Colors.black
                  : widget.conversation.isSettlementDesk
                      ? AppTheme.settleBlue.withValues(alpha: 0.2)
                      : AppTheme.primaryColor.withValues(alpha: 0.15),
              child: widget.conversation.isAdminDesk
                  ? Padding(
                      padding: const EdgeInsets.all(3),
                      child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                    )
                  : Icon(
                      widget.conversation.isSettlementDesk
                          ? Icons.account_balance_wallet_rounded
                          : Icons.person_rounded,
                      color: widget.conversation.isSettlementDesk
                          ? AppTheme.settleBlue
                          : AppTheme.primaryColor,
                      size: 20,
                    ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          widget.conversation.isAdminDesk
                              ? 'Supreme Leader'
                              : widget.conversation.title,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      if (isDesk) ...[
                        const SizedBox(width: 4),
                        const Icon(Icons.verified_rounded, size: 14, color: AppTheme.primaryColor),
                      ],
                    ],
                  ),
                  Text(
                    isDesk
                        ? (widget.conversation.isAdminDesk ? 'Official Priority Desk' : 'Automated Ledger Desk')
                        : (widget.conversation.isOnline ? 'Online' : 'Offline'),
                    style: TextStyle(
                      fontSize: 11,
                      color: widget.conversation.isOnline ? AppTheme.primaryLight : AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (!isDesk) ...[
            IconButton(
              icon: const Icon(Icons.call_rounded, color: AppTheme.primaryColor, size: 22),
              tooltip: 'Voice Call',
              onPressed: () => _startCall('audio'),
            ),
            IconButton(
              icon: const Icon(Icons.videocam_rounded, color: AppTheme.primaryColor, size: 24),
              tooltip: 'Video Call',
              onPressed: () => _startCall('video'),
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // System Notice Header (if Desk)
            if (isDesk)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                color: widget.conversation.isAdminDesk
                    ? AppTheme.adminGold.withValues(alpha: 0.12)
                    : AppTheme.settleBlue.withValues(alpha: 0.12),
                child: Row(
                  children: [
                    Icon(
                      widget.conversation.isAdminDesk ? Icons.admin_panel_settings_rounded : Icons.info_outline_rounded,
                      size: 16,
                      color: widget.conversation.isAdminDesk ? AppTheme.adminGold : AppTheme.settleBlue,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        widget.conversation.isAdminDesk
                            ? 'Supreme Leader priority channel • Direct Executive Oversight.'
                            : 'Official Weekly Settlement Desk: Sunday Payouts & Commission Receipts (Read-Only).',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Messages List
            Expanded(
              child: messages.isEmpty
                  ? Center(
                      child: widget.conversation.isAdminDesk
                          ? Container(
                              margin: const EdgeInsets.all(24),
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppTheme.surfaceElevated,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.borderColor),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Image.asset('assets/logo.png', width: 48, height: 48),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Supreme Leader',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Send any urgent merchant queries, manual deposit verifications, or partner escalations directly to the Supreme Leader. Messages are stored on your device only.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
                                  ),
                                ],
                              ),
                            )
                          : widget.conversation.isSettlementDesk
                              ? Container(
                                  margin: const EdgeInsets.all(24),
                                  padding: const EdgeInsets.all(20),
                                  decoration: BoxDecoration(
                                    color: AppTheme.surfaceElevated,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(color: AppTheme.borderColor),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.account_balance_wallet_rounded, size: 48, color: AppTheme.settleBlue),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Settlement Information Desk',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Official automated broadcast desk. Automated Sunday settlement receipts, payout UTRs, and commission ledger updates will arrive here directly.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 12, color: AppTheme.textSecondary, height: 1.4),
                                      ),
                                    ],
                                  ),
                                )
                              : Text(
                                  'No messages yet.\nStart the conversation below.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                                ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg.senderId == myId;
                        return _buildMessageBubble(msg, isMe);
                      },
                    ),
            ),

            // Message Input Bar
            if (widget.conversation.isSettlementDesk)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  border: Border(top: BorderSide(color: AppTheme.borderColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_rounded, size: 16, color: AppTheme.textMuted),
                    const SizedBox(width: 8),
                    Text(
                      'Official Broadcast Desk • Read-Only Channel',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  border: Border(top: BorderSide(color: AppTheme.borderColor)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceElevated,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.borderColor),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: TextField(
                          controller: _msgController,
                          style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                          maxLines: 4,
                          minLines: 1,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSendMessage(),
                          onChanged: (text) {
                            ref.read(messengerProvider.notifier).sendTyping(widget.conversation.id, text.trim().isNotEmpty);
                          },
                          decoration: InputDecoration(
                            hintText: widget.conversation.isAdminDesk
                                ? 'Type message to Supreme Leader...'
                                : 'Type a message...',
                            hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 14),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(vertical: 10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    CircleAvatar(
                      radius: 21,
                      backgroundColor: AppTheme.primaryColor,
                      child: IconButton(
                        icon: const Icon(
                          Icons.send_rounded,
                          color: Colors.white,
                          size: 19,
                        ),
                        onPressed: _handleSendMessage,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(MessageModel msg, bool isMe) {
    final timeStr = DateFormat('hh:mm a').format(msg.createdAt);

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: isMe ? AppTheme.outgoingBubble : AppTheme.incomingBubble,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(16),
              topRight: const Radius.circular(16),
              bottomLeft: Radius.circular(isMe ? 16 : 4),
              bottomRight: Radius.circular(isMe ? 4 : 16),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe) ...[
                Text(
                  msg.senderId == 'sys_admin' ? 'Supreme Leader' : msg.senderName,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: msg.senderId == 'sys_admin' ? AppTheme.adminGold : AppTheme.primaryLight,
                  ),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                msg.content,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.35,
                  color: isMe ? AppTheme.outgoingBubbleText : AppTheme.incomingBubbleText,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    timeStr,
                    style: TextStyle(
                      fontSize: 10,
                      color: (isMe ? AppTheme.outgoingBubbleText : AppTheme.incomingBubbleText).withValues(alpha: 0.65),
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(
                      msg.deliveryStatus == 'read'
                          ? Icons.done_all_rounded
                          : msg.deliveryStatus == 'delivered'
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                      size: 14,
                      color: msg.deliveryStatus == 'read'
                          ? Colors.cyanAccent
                          : AppTheme.outgoingBubbleText.withValues(alpha: 0.65),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

