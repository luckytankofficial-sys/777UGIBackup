enum CallStatus { idle, incoming, dialing, connected, ended, rejected }

class CallSessionModel {
  final String callId;
  final String callerId;
  final String callerName;
  final String receiverId;
  final String receiverName;
  final String callType; // audio, video, screen_share
  final CallStatus status;
  final DateTime startedAt;

  const CallSessionModel({
    required this.callId,
    required this.callerId,
    required this.callerName,
    required this.receiverId,
    this.receiverName = 'Partner',
    this.callType = 'video',
    this.status = CallStatus.idle,
    required this.startedAt,
  });

  bool isCaller(String myId) => callerId == myId;

  CallSessionModel copyWith({
    String? callId,
    String? callerId,
    String? callerName,
    String? receiverId,
    String? receiverName,
    String? callType,
    CallStatus? status,
    DateTime? startedAt,
  }) {
    return CallSessionModel(
      callId: callId ?? this.callId,
      callerId: callerId ?? this.callerId,
      callerName: callerName ?? this.callerName,
      receiverId: receiverId ?? this.receiverId,
      receiverName: receiverName ?? this.receiverName,
      callType: callType ?? this.callType,
      status: status ?? this.status,
      startedAt: startedAt ?? this.startedAt,
    );
  }
}
