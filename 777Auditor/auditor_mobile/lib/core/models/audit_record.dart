import 'dart:convert';

class AuditRecord {
  final String id;
  final String txHash;
  final String networkId;
  final String networkName;
  final String amount;
  final String currency;
  final bool isOriginal;
  final String tokenContract;
  final bool receivedInAdminWallet;
  final String senderAddress;
  final String recipientAddress;
  final String adminWalletConfig;
  final String blockHeight;
  final String networkFee;
  final DateTime timestamp;
  final String status;
  final String auditedBy;
  final String? agentCode;
  final String? agentEmail;
  final String? agentPhone;

  AuditRecord({
    required this.id,
    required this.txHash,
    required this.networkId,
    required this.networkName,
    required this.amount,
    required this.currency,
    required this.isOriginal,
    required this.tokenContract,
    required this.receivedInAdminWallet,
    required this.senderAddress,
    required this.recipientAddress,
    required this.adminWalletConfig,
    required this.blockHeight,
    required this.networkFee,
    required this.timestamp,
    required this.status,
    required this.auditedBy,
    this.agentCode,
    this.agentEmail,
    this.agentPhone,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'txHash': txHash,
      'networkId': networkId,
      'networkName': networkName,
      'amount': amount,
      'currency': currency,
      'isOriginal': isOriginal,
      'tokenContract': tokenContract,
      'receivedInAdminWallet': receivedInAdminWallet,
      'senderAddress': senderAddress,
      'recipientAddress': recipientAddress,
      'adminWalletConfig': adminWalletConfig,
      'blockHeight': blockHeight,
      'networkFee': networkFee,
      'timestamp': timestamp.toIso8601String(),
      'status': status,
      'auditedBy': auditedBy,
      'agentCode': agentCode,
      'agentEmail': agentEmail,
      'agentPhone': agentPhone,
    };
  }

  factory AuditRecord.fromMap(Map<String, dynamic> map) {
    return AuditRecord(
      id: map['id']?.toString() ?? '',
      txHash: map['txHash']?.toString() ?? '',
      networkId: map['networkId']?.toString() ?? 'bsc',
      networkName: map['networkName']?.toString() ?? 'BNB Smart Chain',
      amount: map['amount']?.toString() ?? '0',
      currency: map['currency']?.toString() ?? 'USDT',
      isOriginal: map['isOriginal'] == true,
      tokenContract: map['tokenContract']?.toString() ?? '',
      receivedInAdminWallet: map['receivedInAdminWallet'] == true,
      senderAddress: map['senderAddress']?.toString() ?? '',
      recipientAddress: map['recipientAddress']?.toString() ?? '',
      adminWalletConfig: map['adminWalletConfig']?.toString() ?? '',
      blockHeight: map['blockHeight']?.toString() ?? '',
      networkFee: map['networkFee']?.toString() ?? '',
      timestamp: DateTime.tryParse(map['timestamp']?.toString() ?? '') ?? DateTime.now(),
      status: map['status']?.toString() ?? 'CONFIRMED',
      auditedBy: map['auditedBy']?.toString() ?? 'Partner',
      agentCode: map['agentCode']?.toString(),
      agentEmail: map['agentEmail']?.toString(),
      agentPhone: map['agentPhone']?.toString(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory AuditRecord.fromJson(String source) => AuditRecord.fromMap(jsonDecode(source));
}
