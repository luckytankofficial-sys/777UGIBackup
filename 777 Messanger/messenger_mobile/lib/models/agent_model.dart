class AgentModel {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String referralCode;
  final String role;
  final bool isOnline;
  final String lastSeen;

  const AgentModel({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.referralCode,
    this.role = 'partner',
    this.isOnline = false,
    this.lastSeen = 'Offline',
  });

  bool get isAdmin => role == 'admin';

  factory AgentModel.fromJson(Map<String, dynamic> json) {
    final r = json['role']?.toString().toLowerCase() ?? 'partner';
    return AgentModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? (r == 'admin' ? 'Official Triple 7 Admin Desk' : 'Agent'),
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      referralCode: json['referralCode']?.toString() ?? json['referral_code']?.toString() ?? (r == 'admin' ? 'ADMIN' : 'AGENT'),
      role: r,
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
    'role': role,
    'isOnline': isOnline,
    'lastSeen': lastSeen,
  };
}
