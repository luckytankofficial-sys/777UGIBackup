import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../models/conversation_model.dart';
import '../../providers/messenger_provider.dart';
import '../chat/chat_screen.dart';

class ChatsScreen extends ConsumerStatefulWidget {
  const ChatsScreen({super.key});

  @override
  ConsumerState<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends ConsumerState<ChatsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    if (now.difference(dt).inDays == 0) {
      return DateFormat('hh:mm a').format(dt);
    } else if (now.difference(dt).inDays < 7) {
      return DateFormat('EEE').format(dt);
    } else {
      return DateFormat('dd/MM/yy').format(dt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final messengerState = ref.watch(messengerProvider);
    final pinned = messengerState.pinnedDesks;
    final direct = messengerState.directConversations.where((c) {
      if (_searchQuery.isEmpty) return true;
      return c.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (c.subtitle?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);
    }).toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(messengerProvider.notifier).fetchConversations(),
      color: AppTheme.primaryColor,
      child: CustomScrollView(
        slivers: [
          // Search Bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search chats & partner agents...',
                    hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: AppTheme.textMuted, size: 20),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: AppTheme.textMuted, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ),
            ),
          ),

          // Pinned Desks Header
          if (pinned.isNotEmpty && _searchQuery.isEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 16, 6),
                child: Row(
                  children: [
                    const Icon(Icons.push_pin_rounded, size: 14, color: AppTheme.primaryColor),
                    const SizedBox(width: 6),
                    Text(
                      'PINNED SYSTEM DESKS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final desk = pinned[index];
                  return _buildSystemDeskCard(desk);
                },
                childCount: pinned.length,
              ),
            ),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Divider(height: 1, thickness: 0.5),
              ),
            ),
          ],

          // Direct Chats Header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 16, 6),
              child: Text(
                _searchQuery.isEmpty ? 'PARTNER CHATS' : 'SEARCH RESULTS',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppTheme.textMuted,
                ),
              ),
            ),
          ),

          // Direct Chats List
          if (direct.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppTheme.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      _searchQuery.isEmpty ? 'No partner chats yet.' : 'No conversations found.',
                      style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Start talking from the Directory tab!',
                      style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final conv = direct[index];
                  return _buildConversationTile(conv);
                },
                childCount: direct.length,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSystemDeskCard(ConversationModel desk) {
    final isAdmin = desk.isAdminDesk;
    final color = isAdmin ? AppTheme.adminGold : AppTheme.settleBlue;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25), width: 1.2),
      ),
      child: ListTile(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (ctx) => ChatScreen(conversation: desk)),
          );
        },
        leading: Stack(
          alignment: Alignment.bottomRight,
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: isAdmin ? Colors.black : color.withValues(alpha: 0.2),
              child: isAdmin
                  ? Padding(
                      padding: const EdgeInsets.all(4),
                      child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                    )
                  : Icon(
                      Icons.account_balance_wallet_rounded,
                      color: color,
                      size: 24,
                    ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.push_pin_rounded, size: 12, color: color),
              ),
            ),
          ],
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                desk.isAdminDesk ? 'Official Triple 7 Admin Desk' : desk.title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.verified_rounded, size: 15, color: color),
          ],
        ),
        subtitle: Text(
          desk.isAdminDesk
              ? (desk.lastMessage?.content ?? 'Priority Direct Line • Executive Escalations')
              : (desk.lastMessage?.content ?? desk.subtitle ?? 'System Desk'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        trailing: Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppTheme.textMuted),
      ),
    );
  }

  Widget _buildConversationTile(ConversationModel conv) {
    final other = conv.otherParticipant;
    final name = conv.title;
    final initial = name.isNotEmpty ? name[0].toUpperCase() : 'A';
    final lastMsg = conv.lastMessage;

    return ListTile(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (ctx) => ChatScreen(conversation: conv)),
        );
      },
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
            child: Text(
              initial,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppTheme.primaryColor,
              ),
            ),
          ),
          if (conv.isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 13,
                height: 13,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppTheme.surfaceColor, width: 2),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
          ),
          Text(
            _formatTime(conv.lastMessageAt),
            style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
          ),
        ],
      ),
      subtitle: Row(
        children: [
          if (other?['referralCode'] != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              margin: const EdgeInsets.only(right: 6),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                other!['referralCode'].toString(),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
          ],
          Expanded(
            child: Text(
              lastMsg?.content ?? 'Tap to chat',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: lastMsg != null ? AppTheme.textSecondary : AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

