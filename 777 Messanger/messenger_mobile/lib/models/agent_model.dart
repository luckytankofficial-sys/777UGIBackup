class AgentModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String referralCode;
  final bool isOnline;
  final String lastSeen;

  const AgentModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.referralCode,
    this.isOnline = false,
    this.lastSeen = 'Offline',
  });

  factory AgentModel.fromJson(Map<String, dynamic> json) {
    return AgentModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Agent',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      referralCode: json['referralCode']?.toString() ?? json['referral_code']?.toString() ?? 'AGENT',
      isOnline: json['isOnline'] == true,
      lastSeen: json['lastSeen']?.toString() ?? 'Offline',
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'phone': phone,
    'referralCode': referralCode,
    'isOnline': isOnline,
    'lastSeen': lastSeen,
  };
}
