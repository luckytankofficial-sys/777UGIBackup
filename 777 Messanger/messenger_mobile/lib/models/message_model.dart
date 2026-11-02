class MessageModel {
  final String id;
  final String conversationId;
  final String senderId;
  final String senderName;
  final String content;
  final String messageType; // text, image, call_log, settlement_card, admin_welcome
  final String? mediaUrl;
  final int? callDuration;
  final String deliveryStatus; // sent, delivered, read
  final DateTime createdAt;

  const MessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.messageType = 'text',
    this.mediaUrl,
    this.callDuration,
    this.deliveryStatus = 'sent',
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id']?.toString() ?? '',
      conversationId: json['conversationId']?.toString() ?? '',
      senderId: json['senderId']?.toString() ?? '',
      senderName: json['senderName']?.toString() ?? 'Agent',
      content: json['content']?.toString() ?? '',
      messageType: json['messageType']?.toString() ?? 'text',
      mediaUrl: json['mediaUrl']?.toString(),
      callDuration: json['callDuration'] is num ? (json['callDuration'] as num).toInt() : null,
      deliveryStatus: json['deliveryStatus']?.toString() ?? 'sent',
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'conversationId': conversationId,
    'senderId': senderId,
    'senderName': senderName,
    'content': content,
    'messageType': messageType,
    'mediaUrl': mediaUrl,
    'callDuration': callDuration,
    'deliveryStatus': deliveryStatus,
    'createdAt': createdAt.toIso8601String(),
  };
}

