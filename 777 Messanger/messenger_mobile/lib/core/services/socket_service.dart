import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../env_config.dart';
import '../../models/message_model.dart';

typedef MessageCallback = void Function(MessageModel message);
typedef TypingCallback = void Function(String conversationId, String agentId, bool isTyping);
typedef StatusCallback = void Function(String agentId, bool isOnline);
typedef CallIncomingCallback = void Function(Map<String, dynamic> callData);
typedef CallAnsweredCallback = void Function(Map<String, dynamic> callData);
typedef CallEndCallback = void Function(String callId, int? duration);
typedef IceCandidateCallback = void Function(Map<String, dynamic> candidateData);
typedef GuestJoinedCallback = void Function(String roomId, String guestName, String socketId);
typedef ConnectionRequestCallback = void Function(Map<String, dynamic> requestData);
typedef ConnectionAcceptedCallback = void Function(Map<String, dynamic> partnerData);

class SocketService {
  static final SocketService instance = SocketService._internal();
  SocketService._internal();

  io.Socket? _socket;
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  String? _currentAgentId;

  MessageCallback? onMessageReceived;
  TypingCallback? onAgentTyping;
  StatusCallback? onStatusChanged;
  CallIncomingCallback? onCallIncoming;
  CallAnsweredCallback? onCallAnswered;
  CallEndCallback? onCallEnded;
  IceCandidateCallback? onIceCandidate;
  GuestJoinedCallback? onGuestJoined;
  ConnectionRequestCallback? onConnectionRequestReceived;
  ConnectionAcceptedCallback? onConnectionAccepted;

  void connect(String agentId, String token) {
    if (_socket != null && _isConnected && _currentAgentId == agentId) {
      return;
    }

    _currentAgentId = agentId;

    _socket?.dispose();

    final opts = io.OptionBuilder()
        .setTransports(['websocket', 'polling'])
        .enableAutoConnect()
        .enableReconnection()
        .setReconnectionDelay(1000)
        .setReconnectionAttempts(100)
        .build();

    _socket = io.io(EnvConfig.socketUrl, opts);

    _socket!.onConnect((_) {
      _isConnected = true;
      if (kDebugMode) print('[SocketService] Connected to ${EnvConfig.socketUrl}');
      _socket!.emit('agent_register', {'agentId': agentId, 'token': token});
    });

    _socket!.onDisconnect((_) {
      _isConnected = false;
      if (kDebugMode) print('[SocketService] Disconnected');
    });

    _socket!.on('new_chat_message', (data) {
      if (data is Map && onMessageReceived != null) {
        final msg = MessageModel.fromJson(Map<String, dynamic>.from(data));
        onMessageReceived!(msg);
      }
    });

    _socket!.on('agent_typing', (data) {
      if (data is Map && onAgentTyping != null) {
        onAgentTyping!(
          data['conversationId']?.toString() ?? '',
          data['agentId']?.toString() ?? '',
          data['isTyping'] == true,
        );
      }
    });

    _socket!.on('agent_status_change', (data) {
      if (data is Map && onStatusChanged != null) {
        onStatusChanged!(
          data['agentId']?.toString() ?? '',
          data['isOnline'] == true,
        );
      }
    });

    _socket!.on('call_incoming', (data) {
      if (data is Map && onCallIncoming != null) {
        onCallIncoming!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call_accepted', (data) {
      if (data is Map && onCallAnswered != null) {
        onCallAnswered!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('call_ended', (data) {
      if (data is Map && onCallEnded != null) {
        onCallEnded!(
          data['callId']?.toString() ?? '',
          data['durationSeconds'] as int?,
        );
      }
    });

    _socket!.on('webrtc_ice_candidate', (data) {
      if (data is Map && onIceCandidate != null) {
        onIceCandidate!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('guest_joined_call', (data) {
      if (data is Map && onGuestJoined != null) {
        onGuestJoined!(
          data['roomId']?.toString() ?? '',
          data['guestName']?.toString() ?? 'Customer',
          data['socketId']?.toString() ?? '',
        );
      }
    });

    _socket!.on('connection_request_received', (data) {
      if (data is Map && onConnectionRequestReceived != null) {
        onConnectionRequestReceived!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('connection_accepted', (data) {
      if (data is Map && onConnectionAccepted != null) {
        onConnectionAccepted!(Map<String, dynamic>.from(data));
      }
    });

    _socket!.connect();
  }

  void sendMessage({
    required String conversationId,
    required String senderId,
    required String senderName,
    required String content,
    String messageType = 'text',
    String? mediaUrl,
  }) {
    _socket?.emit('send_chat_message', {
      'conversationId': conversationId,
      'senderId': senderId,
      'senderName': senderName,
      'content': content,
      'messageType': messageType,
      'mediaUrl': mediaUrl,
    });
  }

  void sendTyping(String conversationId, String agentId, bool isTyping) {
    _socket?.emit('typing_indicator', {
      'conversationId': conversationId,
      'agentId': agentId,
      'isTyping': isTyping,
    });
  }

  void initiateCall({
    required String receiverId,
    required String callerName,
    required String callType,
    required dynamic sdpOffer,
  }) {
    _socket?.emit('call_initiate', {
      'receiverId': receiverId,
      'callerName': callerName,
      'callType': callType,
      'sdpOffer': sdpOffer,
    });
  }

  void answerCall({required String callId, required String callerId, required dynamic sdpAnswer}) {
    _socket?.emit('call_answer', {
      'callId': callId,
      'callerId': callerId,
      'sdpAnswer': sdpAnswer,
    });
  }

  void rejectCall({required String callId, required String callerId, String reason = 'declined'}) {
    _socket?.emit('call_reject', {
      'callId': callId,
      'callerId': callerId,
      'reason': reason,
    });
  }

  void endCall({required String callId, required String targetId, int durationSeconds = 0}) {
    _socket?.emit('call_hangup', {
      'callId': callId,
      'targetId': targetId,
      'durationSeconds': durationSeconds,
    });
  }

  void sendIceCandidate({required String targetId, required dynamic candidate, required String callId}) {
    _socket?.emit('webrtc_ice_candidate', {
      'targetId': targetId,
      'candidate': candidate,
      'callId': callId,
    });
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _isConnected = false;
  }
}
