import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/env_config.dart';
import '../core/services/socket_service.dart';
import '../models/agent_model.dart';
import '../models/conversation_model.dart';
import '../models/message_model.dart';
import 'auth_provider.dart';

class MessengerState {
  final bool isLoading;
  final List<ConversationModel> pinnedDesks;
  final List<ConversationModel> directConversations;
  final List<AgentModel> directoryAgents;
  final Map<String, List<MessageModel>> messagesByConv;
  final Map<String, bool> typingStatus; // convId -> isTyping
  final String? activeConversationId;
  final String? error;

  const MessengerState({
    this.isLoading = false,
    this.pinnedDesks = const [],
    this.directConversations = const [],
    this.directoryAgents = const [],
    this.messagesByConv = const {},
    this.typingStatus = const {},
    this.activeConversationId,
    this.error,
  });

  List<ConversationModel> get allConversations => [...pinnedDesks, ...directConversations];

  MessengerState copyWith({
    bool? isLoading,
    List<ConversationModel>? pinnedDesks,
    List<ConversationModel>? directConversations,
    List<AgentModel>? directoryAgents,
    Map<String, List<MessageModel>>? messagesByConv,
    Map<String, bool>? typingStatus,
    String? activeConversationId,
    String? error,
  }) {
    return MessengerState(
      isLoading: isLoading ?? this.isLoading,
      pinnedDesks: pinnedDesks ?? this.pinnedDesks,
      directConversations: directConversations ?? this.directConversations,
      directoryAgents: directoryAgents ?? this.directoryAgents,
      messagesByConv: messagesByConv ?? this.messagesByConv,
      typingStatus: typingStatus ?? this.typingStatus,
      activeConversationId: activeConversationId ?? this.activeConversationId,
      error: error,
    );
  }
}

class MessengerNotifier extends Notifier<MessengerState> {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  @override
  MessengerState build() {
    _setupSocketListeners();
    return const MessengerState();
  }

  void _setupSocketListeners() {
    final socket = SocketService.instance;

    socket.onMessageReceived = (MessageModel msg) {
      final currentMap = Map<String, List<MessageModel>>.from(state.messagesByConv);
      final list = List<MessageModel>.from(currentMap[msg.conversationId] ?? []);
      
      // Avoid duplicate by ID
      if (!list.any((m) => m.id == msg.id)) {
        list.add(msg);
      }
      currentMap[msg.conversationId] = list;

      // Also update last message in conversation list
      final updatedDirect = state.directConversations.map((c) {
        if (c.id == msg.conversationId) {
          return ConversationModel(
            id: c.id,
            type: c.type,
            isPinned: c.isPinned,
            title: c.title,
            subtitle: c.subtitle,
            lastMessage: msg,
            lastMessageAt: msg.createdAt,
            isOnline: c.isOnline,
            otherParticipant: c.otherParticipant,
          );
        }
        return c;
      }).toList();

      state = state.copyWith(
        messagesByConv: currentMap,
        directConversations: updatedDirect,
      );
    };

    socket.onAgentTyping = (convId, agentId, isTyping) {
      final current = Map<String, bool>.from(state.typingStatus);
      current[convId] = isTyping;
      state = state.copyWith(typingStatus: current);
    };

    socket.onStatusChanged = (agentId, isOnline) {
      final updatedDirect = state.directConversations.map((c) {
        if (c.otherParticipant != null && c.otherParticipant!['id'] == agentId) {
          return ConversationModel(
            id: c.id,
            type: c.type,
            isPinned: c.isPinned,
            title: c.title,
            subtitle: c.subtitle,
            lastMessage: c.lastMessage,
            lastMessageAt: c.lastMessageAt,
            isOnline: isOnline,
            otherParticipant: c.otherParticipant,
          );
        }
        return c;
      }).toList();

      final updatedAgents = state.directoryAgents.map((a) {
        if (a.id == agentId) {
          return AgentModel(
            id: a.id,
            name: a.name,
            email: a.email,
            phone: a.phone,
            referralCode: a.referralCode,
            isOnline: isOnline,
            lastSeen: isOnline ? 'Online' : 'Recently active',
          );
        }
        return a;
      }).toList();

      state = state.copyWith(
        directConversations: updatedDirect,
        directoryAgents: updatedAgents,
      );
    };
  }

  Map<String, String> _getAuthHeaders() {
    final token = ref.read(authProvider).token;
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<void> fetchConversations() async {
    final token = ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: true, error: null);
    try {
      final url = '${EnvConfig.apiBaseUrl}/messenger/conversations';
      final response = await _dio.get(url, options: Options(headers: _getAuthHeaders()));
      final data = response.data;

      if (data['success'] == true) {
        final pinnedList = (data['pinned'] as List? ?? [])
            .map((j) => ConversationModel.fromJson(Map<String, dynamic>.from(j)))
            .toList();

        final directList = (data['conversations'] as List? ?? [])
            .map((j) => ConversationModel.fromJson(Map<String, dynamic>.from(j)))
            .toList();

        state = state.copyWith(
          isLoading: false,
          pinnedDesks: pinnedList,
          directConversations: directList,
        );
      }
    } catch (e) {
      if (kDebugMode) print('[MessengerNotifier] fetchConversations error: $e');
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> fetchDirectory() async {
    final token = ref.read(authProvider).token;
    if (token == null) return;

    try {
      final url = '${EnvConfig.apiBaseUrl}/messenger/directory';
      final response = await _dio.get(url, options: Options(headers: _getAuthHeaders()));
      final data = response.data;

      if (data['success'] == true) {
        final list = (data['agents'] as List? ?? [])
            .map((j) => AgentModel.fromJson(Map<String, dynamic>.from(j)))
            .toList();
        state = state.copyWith(directoryAgents: list);
      }
    } catch (e) {
      if (kDebugMode) print('[MessengerNotifier] fetchDirectory error: $e');
    }
  }

  Future<void> fetchMessages(String conversationId) async {
    final token = ref.read(authProvider).token;
    if (token == null) return;

    try {
      final url = '${EnvConfig.apiBaseUrl}/messenger/messages/$conversationId';
      final response = await _dio.get(url, options: Options(headers: _getAuthHeaders()));
      final data = response.data;

      if (data['success'] == true) {
        final list = (data['messages'] as List? ?? [])
            .map((j) => MessageModel.fromJson(Map<String, dynamic>.from(j)))
            .toList();

        final currentMap = Map<String, List<MessageModel>>.from(state.messagesByConv);
        currentMap[conversationId] = list;
        state = state.copyWith(messagesByConv: currentMap);
      }
    } catch (e) {
      if (kDebugMode) print('[MessengerNotifier] fetchMessages error: $e');
    }
  }

  void sendMessage({
    required String conversationId,
    required String content,
    String messageType = 'text',
    String? mediaUrl,
  }) {
    final auth = ref.read(authProvider);
    final agent = auth.agent;
    if (agent == null) return;

    // Optimistically add to local messages
    final tempMsg = MessageModel(
      id: 'local_${DateTime.now().millisecondsSinceEpoch}',
      conversationId: conversationId,
      senderId: agent.id,
      senderName: agent.name,
      content: content,
      messageType: messageType,
      mediaUrl: mediaUrl,
      deliveryStatus: 'sending',
      createdAt: DateTime.now(),
    );

    final currentMap = Map<String, List<MessageModel>>.from(state.messagesByConv);
    final list = List<MessageModel>.from(currentMap[conversationId] ?? []);
    list.add(tempMsg);
    currentMap[conversationId] = list;
    state = state.copyWith(messagesByConv: currentMap);

    // Send via socket
    SocketService.instance.sendMessage(
      conversationId: conversationId,
      senderId: agent.id,
      senderName: agent.name,
      content: content,
      messageType: messageType,
      mediaUrl: mediaUrl,
    );
  }

  void sendTyping(String conversationId, bool isTyping) {
    final agent = ref.read(authProvider).agent;
    if (agent != null) {
      SocketService.instance.sendTyping(conversationId, agent.id, isTyping);
    }
  }

  Future<Map<String, dynamic>?> createGuestCallRoom() async {
    final token = ref.read(authProvider).token;
    if (token == null) return null;

    try {
      final url = '${EnvConfig.apiBaseUrl}/messenger/rooms/create';
      final response = await _dio.post(url, options: Options(headers: _getAuthHeaders()));
      final data = response.data;
      if (data['success'] == true) {
        return Map<String, dynamic>.from(data['room']);
      }
    } catch (e) {
      if (kDebugMode) print('[MessengerNotifier] createGuestCallRoom error: $e');
    }
    return null;
  }
}

final messengerProvider = NotifierProvider<MessengerNotifier, MessengerState>(MessengerNotifier.new);
