import 'message_model.dart';

class ConversationModel {
  final String id;
  final String type; // direct, admin_desk, settlement_desk
  final bool isPinned;
  final String title;
  final String? subtitle;
  final MessageModel? lastMessage;
  final DateTime lastMessageAt;
  final bool isOnline;
  final Map<String, dynamic>? otherParticipant;

  const ConversationModel({
    required this.id,
    required this.type,
    this.isPinned = false,
    required this.title,
    this.subtitle,
    this.lastMessage,
    required this.lastMessageAt,
    this.isOnline = false,
    this.otherParticipant,
  });

  bool get isAdminDesk => type == 'admin_desk';
  bool get isSettlementDesk => type == 'settlement_desk';
  bool get isSystem => isAdminDesk || isSettlementDesk;

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: json['id']?.toString() ?? '',
      type: json['type']?.toString() ?? 'direct',
      isPinned: json['isPinned'] == true,
      title: json['title']?.toString() ?? (json['otherParticipant']?['name']?.toString() ?? 'Agent Chat'),
      subtitle: json['subtitle']?.toString() ?? json['otherParticipant']?['referralCode']?.toString(),
      lastMessage: json['lastMessage'] != null && json['lastMessage'] is Map
          ? MessageModel.fromJson(Map<String, dynamic>.from(json['lastMessage']))
          : null,
      lastMessageAt: json['lastMessageAt'] != null
          ? (DateTime.tryParse(json['lastMessageAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      isOnline: json['isOnline'] == true,
      otherParticipant: json['otherParticipant'] is Map ? Map<String, dynamic>.from(json['otherParticipant']) : null,
    );
  }
}

