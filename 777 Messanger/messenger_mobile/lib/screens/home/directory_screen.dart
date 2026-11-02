import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/local_chat_storage.dart';
import '../../core/theme/app_theme.dart';
import '../../models/agent_model.dart';
import '../../models/conversation_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/call_provider.dart';
import '../../providers/messenger_provider.dart';
import '../call/call_screen.dart';
import '../chat/chat_screen.dart';

class DirectoryScreen extends ConsumerStatefulWidget {
  const DirectoryScreen({super.key});

  @override
  ConsumerState<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(messengerProvider.notifier).fetchDirectory();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openChatWithAgent(AgentModel agent) {
    final myId = ref.read(authProvider).agent?.id ?? '';
    final convId = LocalChatStorage.getDirectConvId(myId, agent.id);

    final conv = ConversationModel(
      id: convId,
      type: 'direct',
      title: agent.name,
      subtitle: agent.referralCode,
      lastMessageAt: DateTime.now(),
      isOnline: agent.isOnline,
      otherParticipant: agent.toJson(),
    );

    Navigator.push(
      context,
      MaterialPageRoute(builder: (ctx) => ChatScreen(conversation: conv)),
    );
  }

  void _callAgent(AgentModel agent, String callType) async {
    await ref.read(callProvider.notifier).startOutgoingCall(
      receiverId: agent.id,
      receiverName: '${agent.name} (${agent.referralCode})',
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
    final agents = messengerState.directoryAgents.where((a) {
      if (_searchQuery.isEmpty) return true;
      return a.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.referralCode.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          a.phone.contains(_searchQuery);
    }).toList();

    return RefreshIndicator(
      onRefresh: () => ref.read(messengerProvider.notifier).fetchDirectory(),
      color: AppTheme.primaryColor,
      child: Column(
        children: [
          // Search box
          Padding(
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
                  hintText: 'Search partner by name, referral code, or phone...',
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

          // Total verified count bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${agents.length} VERIFIED 777 PARTNERS',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: AppTheme.textMuted,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryLight,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Live Presence',
                      style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 4),

          // Agents list
          Expanded(
            child: agents.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people_outline_rounded, size: 48, color: AppTheme.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          _searchQuery.isEmpty ? 'No partner agents loaded.' : 'No matching partners found.',
                          style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    itemCount: agents.length,
                    itemBuilder: (context, index) {
                      final agent = agents[index];
                      return _buildAgentTile(agent);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildAgentTile(AgentModel agent) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor),
      ),
      child: Row(
        children: [
          // Avatar with online status
          Stack(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                child: Text(
                  agent.name.isNotEmpty ? agent.name[0].toUpperCase() : 'A',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: agent.isOnline ? AppTheme.primaryLight : Colors.grey,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.surfaceColor, width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 12),
          // Name and info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        agent.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.verified_rounded, size: 14, color: AppTheme.primaryColor),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        agent.referralCode,
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      agent.lastSeen,
                      style: TextStyle(
                        fontSize: 11,
                        color: agent.isOnline ? AppTheme.primaryLight : AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Action Buttons: Chat & Call
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.primaryColor, size: 20),
            tooltip: 'Message',
            onPressed: () => _openChatWithAgent(agent),
          ),
          IconButton(
            icon: const Icon(Icons.videocam_outlined, color: AppTheme.primaryColor, size: 22),
            tooltip: 'Video Call',
            onPressed: () => _callAgent(agent, 'video'),
          ),
        ],
      ),
    );
  }
}

