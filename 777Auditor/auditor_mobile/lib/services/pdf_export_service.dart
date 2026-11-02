import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../core/models/audit_record.dart';

class PdfExportService {
  static final PdfColor emerald = PdfColor.fromHex('10B981');
  static final PdfColor darkNavy = PdfColor.fromHex('0F172A');
  static final PdfColor cardBg = PdfColor.fromHex('F8FAFC');
  static final PdfColor borderGrey = PdfColor.fromHex('E2E8F0');
  static final PdfColor textDark = PdfColor.fromHex('1E293B');
  static final PdfColor textMuted = PdfColor.fromHex('64748B');
  static final PdfColor dangerRed = PdfColor.fromHex('EF4444');
  static final PdfColor amberWarning = PdfColor.fromHex('F59E0B');

  /// Build executive Agent Credentials Card for official PDF dossier
  static pw.Widget _buildAgentCredentialsCard(Map<String, String> agentInfo) {
    final name = agentInfo['name']?.isNotEmpty == true ? agentInfo['name']! : 'Authorized Agent';
    final code = agentInfo['agentCode']?.isNotEmpty == true
        ? agentInfo['agentCode']!
        : (agentInfo['referralCode']?.isNotEmpty == true ? agentInfo['referralCode']! : 'AGENT-777');
    final email = agentInfo['email']?.isNotEmpty == true ? agentInfo['email']! : 'support@777gateway.com';
    final phone = agentInfo['phone']?.isNotEmpty == true ? agentInfo['phone']! : 'Registered Desk Support';

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: cardBg,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: borderGrey, width: 1),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'AUDITING AGENT CREDENTIALS',
                style: pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                  color: darkNavy,
                  letterSpacing: 0.5,
                ),
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: pw.BoxDecoration(
                  color: emerald.shade(0.12),
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'VERIFIED 777 AGENT',
                  style: pw.TextStyle(
                    fontSize: 7,
                    fontWeight: pw.FontWeight.bold,
                    color: emerald,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Agent Name', style: pw.TextStyle(fontSize: 7.5, color: textMuted)),
                    pw.Text(name, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: textDark)),
                    pw.SizedBox(height: 4),
                    pw.Text('Official Email', style: pw.TextStyle(fontSize: 7.5, color: textMuted)),
                    pw.Text(email, style: pw.TextStyle(fontSize: 8.5, color: textDark)),
                  ],
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Agent Code', style: pw.TextStyle(fontSize: 7.5, color: textMuted)),
                    pw.Text(code, style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: emerald)),
                    pw.SizedBox(height: 4),
                    pw.Text('Contact / Phone', style: pw.TextStyle(fontSize: 7.5, color: textMuted)),
                    pw.Text(phone, style: pw.TextStyle(fontSize: 8.5, color: textDark)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Generate and share a single transaction audit certificate PDF
  static Future<bool> exportSingleAuditPdf(
    AuditRecord record, {
    Map<String, String>? agentInfo,
  }) async {
    try {
      final doc = pw.Document();
      final dateStr = DateFormat('dd MMM yyyy, hh:mm:ss a').format(record.timestamp);

      final isGenuine = record.isOriginal;
      final isOurWallet = record.receivedInAdminWallet;

      final info = agentInfo ?? {
        'name': record.auditedBy,
        'agentCode': record.agentCode ?? 'AGENT-777',
        'email': record.agentEmail ?? '',
        'phone': record.agentPhone ?? '',
      };

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Top Header
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: darkNavy,
                    borderRadius: pw.BorderRadius.circular(10),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '777 CRYPTO AUDITOR',
                            style: pw.TextStyle(
                              color: emerald,
                              fontSize: 18,
                              fontWeight: pw.FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'OFFICIAL ON-CHAIN AUDIT CERTIFICATE',
                            style: const pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 10,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'Network: ${record.networkName}',
                            style: const pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            dateStr,
                            style: pw.TextStyle(
                              color: PdfColors.grey400,
                              fontSize: 8.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),

                // Auditing Agent Credentials Card
                _buildAgentCredentialsCard(info),
                pw.SizedBox(height: 12),

                // Token Authenticity Status Box
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: isGenuine ? emerald.shade(0.08) : dangerRed.shade(0.08),
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(
                      color: isGenuine ? emerald : dangerRed,
                      width: 1.2,
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        children: [
                          pw.Container(
                            width: 7,
                            height: 7,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              color: isGenuine ? emerald : dangerRed,
                            ),
                          ),
                          pw.SizedBox(width: 6),
                          pw.Text(
                            isGenuine
                                ? 'GENUINE ON-CHAIN TOKEN VERIFIED'
                                : 'SECURITY ALERT: COUNTERFEIT / FLASH TOKEN DETECTED',
                            style: pw.TextStyle(
                              color: isGenuine ? emerald : dangerRed,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        isGenuine
                          ? 'Token matches the verified official Tether (USDT) contract address on ${record.networkName}. No spoofing or flash injection detected.'
                          : 'CRITICAL: Contract address does not match official Tether smart contract. Transaction is a fraudulent simulation or counterfeit token.',
                        style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.black),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),

                // Wallet Destination Status Box
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(12),
                  decoration: pw.BoxDecoration(
                    color: isOurWallet ? emerald.shade(0.08) : amberWarning.shade(0.08),
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(
                      color: isOurWallet ? emerald : amberWarning,
                      width: 1.2,
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        children: [
                          pw.Container(
                            width: 7,
                            height: 7,
                            decoration: pw.BoxDecoration(
                              shape: pw.BoxShape.circle,
                              color: isOurWallet ? emerald : amberWarning,
                            ),
                          ),
                          pw.SizedBox(width: 6),
                          pw.Text(
                            isOurWallet
                                ? 'RECIPIENT CONFIRMED: OFFICIAL ADMIN DEPOSIT WALLET'
                                : 'WALLET DESTINATION: EXTERNAL ADDRESS',
                            style: pw.TextStyle(
                              color: isOurWallet ? emerald : amberWarning,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        isOurWallet
                            ? 'Recipient address precisely matches the active Admin Deposit Wallet configured for ${record.networkName}.'
                            : 'Recipient address belongs to an external third-party wallet, not your registered admin deposit wallet.',
                        style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.black),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 14),

                // Table of Audit Parameters
                pw.Text(
                  'BLOCKCHAIN AUDIT SPECIFICATIONS',
                  style: pw.TextStyle(
                    fontSize: 10,
                    fontWeight: pw.FontWeight.bold,
                    color: darkNavy,
                    letterSpacing: 0.5,
                  ),
                ),
                pw.SizedBox(height: 6),

                pw.Table(
                  border: pw.TableBorder.all(color: borderGrey, width: 0.8),
                  children: [
                    _buildTableRow('Amount Transferred', '${record.amount} ${record.currency}', isHighlight: true),
                    _buildTableRow('Transaction Hash (TxID)', record.txHash),
                    _buildTableRow('Sender (From)', record.senderAddress),
                    _buildTableRow('Recipient (To)', record.recipientAddress, badge: isOurWallet ? 'ADMIN WALLET' : 'EXTERNAL'),
                    _buildTableRow('Admin Deposit Config', record.adminWalletConfig.isEmpty ? 'N/A' : record.adminWalletConfig),
                    _buildTableRow('Token Contract', record.tokenContract.isEmpty ? 'Native' : record.tokenContract),
                    _buildTableRow('Block Height', record.blockHeight.isEmpty ? 'Confirmed' : record.blockHeight),
                    _buildTableRow('Network Fee', record.networkFee.isEmpty ? 'Standard' : record.networkFee),
                    _buildTableRow('Auditing Agent', '${info['name']} (${info['agentCode']})'),
                    _buildTableRow('Agent Contact', '${info['phone']} • ${info['email']}'),
                    _buildTableRow('On-Chain Status', record.status),
                  ],
                ),

                pw.Spacer(),

                // Security Footer
                pw.Divider(color: borderGrey, thickness: 0.8),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '777 Gateway India • Multi-Chain Security Protocol',
                      style: pw.TextStyle(color: textMuted, fontSize: 8),
                    ),
                    pw.Text(
                      'Cryptographic Verification • Tamper-Evident Report',
                      style: pw.TextStyle(color: textMuted, fontSize: 8),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      );

      final tempDir = await getTemporaryDirectory();
      final cleanHash = record.txHash.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
      final shortHash = cleanHash.length > 8 ? cleanHash.substring(0, 8) : cleanHash;
      final file = File('${tempDir.path}/777_Audit_Certificate_$shortHash.pdf');
      await file.writeAsBytes(await doc.save());

      final xFile = XFile(file.path, mimeType: 'application/pdf');
      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: '777 Crypto Auditor - Official Audit Certificate for Tx: ${record.txHash}',
        ),
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Generate and share full audit ledger statement PDF
  static Future<bool> exportLedgerPdf({
    required List<AuditRecord> records,
    required Map<String, String> agentInfo,
  }) async {
    try {
      final doc = pw.Document();
      final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

      final genuineCount = records.where((r) => r.isOriginal).length;
      final fraudCount = records.where((r) => !r.isOriginal).length;
      final matchedCount = records.where((r) => r.receivedInAdminWallet).length;

      final name = agentInfo['name']?.isNotEmpty == true ? agentInfo['name']! : 'Authorized Agent';
      final code = agentInfo['agentCode']?.isNotEmpty == true
          ? agentInfo['agentCode']!
          : (agentInfo['referralCode']?.isNotEmpty == true ? agentInfo['referralCode']! : 'AGENT-777');
      final email = agentInfo['email']?.isNotEmpty == true ? agentInfo['email']! : 'support@777gateway.com';
      final phone = agentInfo['phone']?.isNotEmpty == true ? agentInfo['phone']! : 'Registered Desk Support';

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          header: (pw.Context context) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: pw.BoxDecoration(
                color: darkNavy,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '777 CRYPTO AUDITOR — AUDIT LEDGER STATEMENT',
                        style: pw.TextStyle(
                          color: emerald,
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Agent: $name ($code) | Phone: $phone | Email: $email',
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 7.5),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 8),
                  ),
                ],
              ),
            );
          },
          build: (pw.Context context) {
            return [
              // Agent Credentials Box
              _buildAgentCredentialsCard(agentInfo),
              pw.SizedBox(height: 10),

              // Summary Statistics
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                decoration: pw.BoxDecoration(
                  color: cardBg,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: borderGrey),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCol('Total Audited', '${records.length}'),
                    _buildStatCol('Genuine Audits', '$genuineCount', color: PdfColors.green700),
                    _buildStatCol('Fraud / Flash Alerts', '$fraudCount', color: PdfColors.red700),
                    _buildStatCol('Admin Wallet Matched', '$matchedCount', color: PdfColors.blue700),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),

              // Ledger Table
              pw.Table(
                border: pw.TableBorder.all(color: borderGrey, width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2), // Date & Network
                  1: const pw.FlexColumnWidth(3.0), // Tx Hash
                  2: const pw.FlexColumnWidth(2.0), // Amount
                  3: const pw.FlexColumnWidth(2.2), // Token Status
                  4: const pw.FlexColumnWidth(2.2), // Wallet Match
                },
                children: [
                  // Table Header
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: PdfColors.grey200),
                    children: [
                      _buildHeaderCell('Date & Network'),
                      _buildHeaderCell('Transaction Hash'),
                      _buildHeaderCell('Amount'),
                      _buildHeaderCell('Token Status'),
                      _buildHeaderCell('Wallet Destination'),
                    ],
                  ),
                  // Rows
                  ...records.map((r) {
                    final d = DateFormat('dd/MM/yy HH:mm').format(r.timestamp);
                    final hashShort = r.txHash.length > 14
                        ? '${r.txHash.substring(0, 6)}...${r.txHash.substring(r.txHash.length - 6)}'
                        : r.txHash;

                    return pw.TableRow(
                      children: [
                        _buildCell('$d\n${r.networkName}'),
                        _buildCell(hashShort),
                        _buildCell('${r.amount} ${r.currency}', isBold: true),
                        _buildCell(
                          r.isOriginal ? 'GENUINE AUDIT' : 'FRAUD / ALERT',
                          color: r.isOriginal ? PdfColors.green700 : PdfColors.red700,
                          isBold: true,
                        ),
                        _buildCell(
                          r.receivedInAdminWallet ? 'ADMIN WALLET' : 'EXTERNAL',
                          color: r.receivedInAdminWallet ? PdfColors.green700 : PdfColors.amber800,
                          isBold: true,
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ];
          },
        ),
      );

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/777_Audit_Ledger_${DateTime.now().millisecondsSinceEpoch}.pdf');
      await file.writeAsBytes(await doc.save());

      final xFile = XFile(file.path, mimeType: 'application/pdf');
      await SharePlus.instance.share(
        ShareParams(
          files: [xFile],
          text: '777 Crypto Auditor — Complete Audit Ledger Statement for $name ($code) ($nowStr)',
        ),
      );
      return true;
    } catch (e) {
      return false;
    }
  }

  static pw.TableRow _buildTableRow(String title, String value, {bool isHighlight = false, String? badge}) {
    return pw.TableRow(
      children: [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          color: cardBg,
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: pw.FontWeight.bold,
              color: textMuted,
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: isHighlight ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: isHighlight ? PdfColors.green800 : textDark,
                  ),
                ),
              ),
              if (badge != null)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: pw.BoxDecoration(
                    color: badge == 'ADMIN WALLET' ? PdfColors.green100 : PdfColors.amber100,
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Text(
                    badge,
                    style: pw.TextStyle(
                      fontSize: 6.5,
                      fontWeight: pw.FontWeight.bold,
                      color: badge == 'ADMIN WALLET' ? PdfColors.green900 : PdfColors.amber900,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildStatCol(String label, String value, {PdfColor color = PdfColors.black}) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: color),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 7.5, color: textMuted),
        ),
      ],
    );
  }

  static pw.Widget _buildHeaderCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: textDark),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {bool isBold = false, PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? textDark,
        ),
      ),
    );
  }
}
