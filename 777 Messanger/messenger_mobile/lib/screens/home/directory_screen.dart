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

class _DirectoryScreenState extends ConsumerState<DirectoryScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  bool _hasSearched = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(messengerProvider.notifier).fetchConnections();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _performSearch() {
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      setState(() => _hasSearched = true);
      ref.read(messengerProvider.notifier).searchPartners(query);
    }
  }

  void _sendRequest(String targetId, String partnerName) async {
    final success = await ref.read(messengerProvider.notifier).sendConnectionRequest(targetId);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connection request sent to $partnerName!'),
          backgroundColor: AppTheme.primaryColor,
        ),
      );
      // Re-trigger search to update button state
      _performSearch();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to send request. Already connected or pending.'),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  void _respondRequest(String reqId, String action, String partnerName) async {
    final success = await ref.read(messengerProvider.notifier).respondConnectionRequest(reqId, action);
    if (!mounted) return;

    if (success) {
      final msg = action == 'accept'
          ? 'Connected with $partnerName! You can now chat and call.'
          : 'Request declined.';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg),
          backgroundColor: action == 'accept' ? AppTheme.primaryColor : Colors.grey[800],
        ),
      );
    }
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
    final state = ref.watch(messengerProvider);
    final pendingCount = state.pendingReceivedRequests.length;
    final connCount = state.connections.length;

    return Column(
      children: [
        // Tab Header
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.borderColor),
          ),
          child: TabBar(
            controller: _tabController,
            indicator: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(12),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: Colors.white,
            unselectedLabelColor: AppTheme.textMuted,
            labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
            tabs: [
              const Tab(
                icon: Icon(Icons.person_search_rounded, size: 18),
                text: 'Find Partner',
              ),
              Tab(
                icon: Badge(
                  isLabelVisible: pendingCount > 0,
                  label: Text('$pendingCount'),
                  child: const Icon(Icons.notifications_active_outlined, size: 18),
                ),
                text: 'Requests',
              ),
              Tab(
                icon: const Icon(Icons.people_alt_rounded, size: 18),
                text: 'My Partners ($connCount)',
              ),
            ],
          ),
        ),

        // Tab Views
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildFindPartnerTab(state),
              _buildRequestsTab(state),
              _buildConnectionsTab(state),
            ],
          ),
        ),
      ],
    );
  }

  // --- TAB 1: FIND PARTNER (NO PUBLIC LISTING, SEARCH BY REFERRAL CODE) ---
  Widget _buildFindPartnerTab(MessengerState state) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      children: [
        // Notice banner
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
          ),
          child: Row(
            children: [
              const Icon(Icons.shield_rounded, color: AppTheme.primaryLight, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Partner privacy active. Connect with another 777 Agent by entering their Referral Code or Agent Code.',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12, height: 1.3),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        // Search Bar
        Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.borderColor),
                ),
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: AppTheme.textPrimary, fontSize: 14),
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _performSearch(),
                  decoration: InputDecoration(
                    hintText: 'Enter Referral Code (e.g. AGENT1244)...',
                    hintStyle: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: AppTheme.textMuted, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: AppTheme.textMuted, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _hasSearched = false);
                              ref.read(messengerProvider.notifier).searchPartners('');
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton(
              onPressed: state.isSearching ? null : _performSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: state.isSearching
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'SEARCH',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.white),
                    ),
            ),
          ],
        ),

        const SizedBox(height: 18),

        // Results
        if (state.isSearching)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            ),
          )
        else if (_hasSearched && state.searchResults.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              children: [
                Icon(Icons.search_off_rounded, size: 40, color: AppTheme.textMuted),
                const SizedBox(height: 10),
                Text(
                  'No partner found for "${_searchController.text}"',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Please confirm the referral code with your partner and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                ),
              ],
            ),
          )
        else if (state.searchResults.isNotEmpty)
          ...state.searchResults.map((partner) => _buildPartnerSearchResultCard(partner)),
      ],
    );
  }

  Widget _buildPartnerSearchResultCard(Map<String, dynamic> partner) {
    final name = partner['name']?.toString() ?? 'Partner';
    final refCode = partner['referralCode']?.toString() ?? 'AGENT';
    final pid = partner['id']?.toString() ?? '';
    final isOnline = partner['isOnline'] == true;
    final connectionStatus = partner['connectionStatus']?.toString() ?? 'none';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Stack(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'P',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                  ),
                  if (isOnline)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.greenAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppTheme.surfaceColor, width: 2),
                        ),
                      ),
                    ),
                ],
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
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            '777 VERIFIED',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Referral Code: $refCode',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryLight,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Action Button based on connection status
          if (connectionStatus == 'connected')
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final agent = AgentModel.fromJson(partner);
                      _openChatWithAgent(agent);
                    },
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16, color: AppTheme.primaryLight),
                    label: const Text('MESSAGE', style: TextStyle(color: AppTheme.primaryLight, fontWeight: FontWeight.bold)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppTheme.primaryColor),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      final agent = AgentModel.fromJson(partner);
                      _callAgent(agent, 'video');
                    },
                    icon: const Icon(Icons.videocam_rounded, size: 16, color: Colors.white),
                    label: const Text('CALL', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            )
          else if (connectionStatus == 'pending_sent')
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.hourglass_empty_rounded, size: 16, color: Colors.amber),
                  SizedBox(width: 8),
                  Text(
                    'REQUEST SENT • PENDING ACCEPTANCE',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.amber,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            )
          else if (connectionStatus == 'pending_received')
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      _respondRequest(partner['requestId'] ?? '', 'accept', name);
                    },
                    icon: const Icon(Icons.check_circle_rounded, size: 16, color: Colors.white),
                    label: const Text('ACCEPT REQUEST', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            )
          else
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _sendRequest(pid, name),
                icon: const Icon(Icons.person_add_rounded, size: 18, color: Colors.white),
                label: const Text(
                  'SEND CONNECTION REQUEST',
                  style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5, color: Colors.white),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // --- TAB 2: PENDING REQUESTS ---
  Widget _buildRequestsTab(MessengerState state) {
    final list = state.pendingReceivedRequests;

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.mark_email_read_outlined, size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 12),
            Text(
              'No pending connection requests',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'When other partners send you an invite by code, it will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(messengerProvider.notifier).fetchConnections(),
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        itemCount: list.length,
        itemBuilder: (ctx, idx) {
          final req = list[idx];
          final reqId = req['id']?.toString() ?? '';
          final fromAgent = req['fromAgent'] as Map? ?? {};
          final name = fromAgent['name']?.toString() ?? '777 Partner';
          final refCode = fromAgent['referralCode']?.toString() ?? 'AGENT';

          return Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'P',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Referral Code: $refCode',
                            style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _respondRequest(reqId, 'accept', name),
                        icon: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
                        label: const Text('ACCEPT', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _respondRequest(reqId, 'decline', name),
                        icon: const Icon(Icons.close_rounded, size: 16, color: Colors.redAccent),
                        label: const Text('DECLINE', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  // --- TAB 3: MY CONNECTED PARTNERS ---
  Widget _buildConnectionsTab(MessengerState state) {
    final list = state.connections;

    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.group_outlined, size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 12),
            Text(
              'No connected partners yet',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Switch to "Find Partner" and search another agent by Referral Code to send an invite.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: AppTheme.textMuted),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => ref.read(messengerProvider.notifier).fetchConnections(),
      color: AppTheme.primaryColor,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        itemCount: list.length,
        itemBuilder: (ctx, idx) {
          final agent = list[idx];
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
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                      child: Text(
                        agent.name.isNotEmpty ? agent.name[0].toUpperCase() : 'A',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryLight),
                      ),
                    ),
                    if (agent.isOnline)
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: Colors.greenAccent,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.surfaceColor, width: 2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        agent.name,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${agent.referralCode} • ${agent.lastSeen}',
                        style: TextStyle(
                          fontSize: 11,
                          color: agent.isOnline ? Colors.greenAccent : AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chat_bubble_outline_rounded, color: AppTheme.primaryLight, size: 20),
                  tooltip: 'Chat',
                  onPressed: () => _openChatWithAgent(agent),
                ),
                IconButton(
                  icon: const Icon(Icons.videocam_outlined, color: AppTheme.primaryLight, size: 20),
                  tooltip: 'Video Call',
                  onPressed: () => _callAgent(agent, 'video'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
