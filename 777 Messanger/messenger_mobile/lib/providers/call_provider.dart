import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../core/services/socket_service.dart';
import '../core/services/webrtc_service.dart';
import '../core/services/local_chat_storage.dart';
import '../models/call_session_model.dart';
import 'auth_provider.dart';

class CallUiState {
  final CallSessionModel? currentSession;
  final bool isInCall;
  final bool isIncoming;
  final bool isMuted;
  final bool isCameraOff;
  final bool isScreenSharing;
  final int callDurationSeconds;
  final String statusText;

  const CallUiState({
    this.currentSession,
    this.isInCall = false,
    this.isIncoming = false,
    this.isMuted = false,
    this.isCameraOff = false,
    this.isScreenSharing = false,
    this.callDurationSeconds = 0,
    this.statusText = 'Idle',
  });

  CallUiState copyWith({
    CallSessionModel? currentSession,
    bool? isInCall,
    bool? isIncoming,
    bool? isMuted,
    bool? isCameraOff,
    bool? isScreenSharing,
    int? callDurationSeconds,
    String? statusText,
    bool clearSession = false,
  }) {
    return CallUiState(
      currentSession: clearSession ? null : (currentSession ?? this.currentSession),
      isInCall: isInCall ?? this.isInCall,
      isIncoming: isIncoming ?? this.isIncoming,
      isMuted: isMuted ?? this.isMuted,
      isCameraOff: isCameraOff ?? this.isCameraOff,
      isScreenSharing: isScreenSharing ?? this.isScreenSharing,
      callDurationSeconds: callDurationSeconds ?? this.callDurationSeconds,
      statusText: statusText ?? this.statusText,
    );
  }
}

class CallNotifier extends Notifier<CallUiState> {
  final WebRtcService webrtc = WebRtcService();
  Timer? _callTimer;

  @override
  CallUiState build() {
    _initWebRtcAndListeners();
    return const CallUiState();
  }

  Future<void> _initWebRtcAndListeners() async {
    await webrtc.initRenderers();
    final socket = SocketService.instance;

    socket.onCallIncoming = (data) async {
      final callId = data['callId']?.toString() ?? 'call_${DateTime.now().millisecondsSinceEpoch}';
      final callerId = data['callerId']?.toString() ?? '';
      final callerName = data['callerName']?.toString() ?? 'Agent';
      final callType = data['callType']?.toString() ?? 'video';

      final session = CallSessionModel(
        callId: callId,
        callerId: callerId,
        callerName: callerName,
        receiverId: ref.read(authProvider).agent?.id ?? '',
        receiverName: ref.read(authProvider).agent?.name ?? 'Me',
        callType: callType,
        status: CallStatus.incoming,
        startedAt: DateTime.now(),
      );

      state = state.copyWith(
        currentSession: session,
        isInCall: true,
        isIncoming: true,
        statusText: 'Incoming ${callType.toUpperCase()} call...',
      );

      // Handle offer SDP if present
      if (data['sdpOffer'] != null) {
        final offerMap = data['sdpOffer'] as Map;
        final offer = RTCSessionDescription(
          offerMap['sdp']?.toString() ?? '',
          offerMap['type']?.toString() ?? 'offer',
        );
        await webrtc.createPeerConnectionInstance();
        await webrtc.setRemoteDescription(offer);
      }
    };

    socket.onCallAnswered = (data) async {
      _startCallTimer();
      state = state.copyWith(
        statusText: 'Connected',
        isIncoming: false,
      );

      if (data['sdpAnswer'] != null) {
        final answerMap = data['sdpAnswer'] as Map;
        final answer = RTCSessionDescription(
          answerMap['sdp']?.toString() ?? '',
          answerMap['type']?.toString() ?? 'answer',
        );
        await webrtc.setRemoteDescription(answer);
      }
    };

    socket.onIceCandidate = (data) async {
      if (data['candidate'] != null) {
        final candMap = data['candidate'] as Map;
        final cand = RTCIceCandidate(
          candMap['candidate']?.toString(),
          candMap['sdpMid']?.toString(),
          candMap['sdpMLineIndex'] as int?,
        );
        await webrtc.addCandidate(cand);
      }
    };

    socket.onCallEnded = (callId, duration) {
      _endSession();
    };

    webrtc.onIceCandidate = (candidate) {
      final session = state.currentSession;
      if (session != null) {
        final targetId = session.isCaller(ref.read(authProvider).agent?.id ?? '')
            ? session.receiverId
            : session.callerId;

        socket.sendIceCandidate(
          targetId: targetId,
          candidate: candidate.toMap(),
          callId: session.callId,
        );
      }
    };
  }

  void _startCallTimer() {
    _callTimer?.cancel();
    state = state.copyWith(callDurationSeconds: 0);
    _callTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      state = state.copyWith(callDurationSeconds: state.callDurationSeconds + 1);
    });
  }

  Future<void> startOutgoingCall({
    required String receiverId,
    required String receiverName,
    String callType = 'video',
  }) async {
    final myAgent = ref.read(authProvider).agent;
    if (myAgent == null) return;

    final isVideo = callType != 'audio';
    await webrtc.startLocalStream(isVideo: isVideo);
    final offer = await webrtc.createOffer(isVideo: isVideo);

    final callId = 'call_${DateTime.now().millisecondsSinceEpoch}';
    final session = CallSessionModel(
      callId: callId,
      callerId: myAgent.id,
      callerName: myAgent.name,
      receiverId: receiverId,
      receiverName: receiverName,
      callType: callType,
      status: CallStatus.dialing,
      startedAt: DateTime.now(),
    );

    state = state.copyWith(
      currentSession: session,
      isInCall: true,
      isIncoming: false,
      statusText: 'Ringing $receiverName...',
    );

    SocketService.instance.initiateCall(
      receiverId: receiverId,
      callerName: myAgent.name,
      callType: callType,
      sdpOffer: offer.toMap(),
    );
  }

  Future<void> acceptCall() async {
    final session = state.currentSession;
    if (session == null) return;

    final isVideo = session.callType != 'audio';
    await webrtc.startLocalStream(isVideo: isVideo);
    final answer = await webrtc.createAnswer(
      await webrtc.createOffer(isVideo: isVideo),
      isVideo: isVideo,
    );

    SocketService.instance.answerCall(
      callId: session.callId,
      callerId: session.callerId,
      sdpAnswer: answer.toMap(),
    );

    _startCallTimer();
    state = state.copyWith(
      isIncoming: false,
      statusText: 'Connected',
    );
  }

  void rejectCall() {
    final session = state.currentSession;
    if (session != null) {
      SocketService.instance.rejectCall(
        callId: session.callId,
        callerId: session.callerId,
      );
    }
    _endSession();
  }

  void endCall() {
    final session = state.currentSession;
    if (session != null) {
      final myId = ref.read(authProvider).agent?.id ?? '';
      final targetId = session.isCaller(myId) ? session.receiverId : session.callerId;

      SocketService.instance.endCall(
        callId: session.callId,
        targetId: targetId,
        durationSeconds: state.callDurationSeconds,
      );
    }
    _endSession();
  }

  void _endSession() {
    final session = state.currentSession;
    if (session != null) {
      final myId = ref.read(authProvider).agent?.id ?? '';
      final isCaller = session.isCaller(myId);
      final remoteName = isCaller ? session.receiverName : session.callerName;
      final remoteId = isCaller ? session.receiverId : session.callerId;
      final duration = state.callDurationSeconds;

      String statusStr;
      if (duration > 0) {
        final m = duration ~/ 60;
        final s = duration % 60;
        statusStr = 'Answered (${m}m ${s}s)';
      } else if (isCaller) {
        statusStr = 'Outgoing (Cancelled)';
      } else {
        statusStr = 'Missed';
      }

      final log = CallLogModel(
        id: session.callId,
        remoteName: remoteName,
        remoteReferralCode: 'PARTNER',
        remoteId: remoteId,
        callType: session.callType,
        isIncoming: !isCaller,
        durationSeconds: duration,
        status: statusStr,
        timestamp: session.startedAt,
      );

      LocalChatStorage.saveCallLog(log);
    }

    _callTimer?.cancel();
    _callTimer = null;
    webrtc.dispose();
    state = state.copyWith(
      clearSession: true,
      isInCall: false,
      isIncoming: false,
      callDurationSeconds: 0,
      statusText: 'Ended',
    );
  }

  void toggleMute() {
    webrtc.toggleMute();
    state = state.copyWith(isMuted: webrtc.isMuted);
  }

  void toggleCamera() {
    webrtc.toggleCamera();
    state = state.copyWith(isCameraOff: webrtc.isCameraOff);
  }

  void switchCamera() {
    webrtc.switchCamera();
  }

  Future<void> toggleScreenShare() async {
    await webrtc.toggleScreenShare();
    state = state.copyWith(isScreenSharing: webrtc.isScreenSharing);
  }
}

final callProvider = NotifierProvider<CallNotifier, CallUiState>(CallNotifier.new);
