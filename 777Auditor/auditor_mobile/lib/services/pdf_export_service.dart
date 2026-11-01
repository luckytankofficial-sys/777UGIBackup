import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../core/models/audit_record.dart';

class PdfExportService {
  /// Generate and share a single transaction audit certificate PDF
  static Future<bool> exportSingleAuditPdf(AuditRecord record) async {
    try {
      final doc = pw.Document();
      final dateStr = DateFormat('dd MMM yyyy, hh:mm:ss a').format(record.timestamp);

      final isGenuine = record.isOriginal;
      final isOurWallet = record.receivedInAdminWallet;

      final primaryColor = PdfColor.fromHex('10B981'); // Emerald
      final errorColor = PdfColor.fromHex('EF4444'); // Crimson
      final darkBg = PdfColor.fromHex('0F172A'); // Slate dark

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Header
                pw.Container(
                  padding: const pw.EdgeInsets.all(16),
                  decoration: pw.BoxDecoration(
                    color: darkBg,
                    borderRadius: pw.BorderRadius.circular(12),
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
                              color: primaryColor,
                              fontSize: 20,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            'OFFICIAL ON-CHAIN AUDIT CERTIFICATE',
                            style: const pw.TextStyle(
                              color: PdfColors.white,
                              fontSize: 11,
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
                              fontSize: 11,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Date: $dateStr',
                            style: pw.TextStyle(
                              color: PdfColors.grey400,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 16),

                // Notice 1: Token Authenticity
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: isGenuine ? primaryColor.shade(0.1) : errorColor.shade(0.1),
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(
                      color: isGenuine ? primaryColor : errorColor,
                      width: 1.5,
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        isGenuine
                            ? 'TOKEN STATUS: ORIGINAL USDT (100% GENUINE) [VERIFIED]'
                            : 'TOKEN STATUS: CRITICAL FRAUD: FAKE / FLASH USDT [REJECTED]',
                        style: pw.TextStyle(
                          color: isGenuine ? primaryColor : errorColor,
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        isGenuine
                            ? 'Smart contract matches official Tether Treasury contract on ${record.networkName}. Real asset verified.'
                            : 'Smart contract does NOT match official Tether contract. Counterfeit/unbacked clone token.',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 12),

                // Notice 2: Wallet Match
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(14),
                  decoration: pw.BoxDecoration(
                    color: isOurWallet ? primaryColor.shade(0.1) : PdfColors.amber.shade(0.1),
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(
                      color: isOurWallet ? primaryColor : PdfColors.amber700,
                      width: 1.5,
                    ),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        isOurWallet
                            ? 'WALLET DESTINATION: RECEIVED IN REGISTERED ADMIN WALLET [CONFIRMED]'
                            : 'WALLET DESTINATION: NOT RECEIVED IN REGISTERED ADMIN WALLET [EXTERNAL]',
                        style: pw.TextStyle(
                          color: isOurWallet ? primaryColor : PdfColors.amber800,
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        isOurWallet
                            ? 'Recipient address precisely matches the active Admin Deposit Wallet configured for ${record.networkName}.'
                            : 'Recipient address belongs to an external third-party wallet, not your registered admin deposit wallet.',
                        style: const pw.TextStyle(fontSize: 10, color: PdfColors.black),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 18),

                // Table of Audit Parameters
                pw.Text(
                  'BLOCKCHAIN AUDIT SPECIFICATION',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: darkBg,
                  ),
                ),
                pw.SizedBox(height: 8),

                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.8),
                  children: [
                    _buildTableRow('Amount Transferred', '${record.amount} ${record.currency}', isHighlight: true),
                    _buildTableRow('Transaction Hash', record.txHash),
                    _buildTableRow('Sender (From)', record.senderAddress),
                    _buildTableRow('Recipient (To)', record.recipientAddress, badge: isOurWallet ? 'ADMIN WALLET' : 'EXTERNAL'),
                    _buildTableRow('Admin Wallet Config', record.adminWalletConfig.isEmpty ? 'N/A' : record.adminWalletConfig),
                    _buildTableRow('Official Contract Verified', record.tokenContract.isEmpty ? 'N/A' : record.tokenContract),
                    _buildTableRow('Block Height', record.blockHeight.isEmpty ? 'Confirmed' : record.blockHeight),
                    _buildTableRow('Network Fee', record.networkFee.isEmpty ? 'Standard' : record.networkFee),
                    _buildTableRow('Audited By (Partner)', record.auditedBy),
                    _buildTableRow('On-Chain Status', record.status),
                  ],
                ),

                pw.Spacer(),

                // Security Footer
                pw.Divider(color: PdfColors.grey400),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '777 Gateway India • Multi-Chain Security Protocol',
                      style: pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
                    ),
                    pw.Text(
                      'Cryptographic Verification • Official Document',
                      style: pw.TextStyle(color: PdfColors.grey600, fontSize: 9),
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
    required String partnerName,
  }) async {
    try {
      final doc = pw.Document();
      final nowStr = DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now());

      final genuineCount = records.where((r) => r.isOriginal).length;
      final fraudCount = records.where((r) => !r.isOriginal).length;
      final matchedCount = records.where((r) => r.receivedInAdminWallet).length;

      final primaryColor = PdfColor.fromHex('10B981');
      final darkBg = PdfColor.fromHex('0F172A');

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          header: (pw.Context context) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 12),
              padding: const pw.EdgeInsets.all(12),
              decoration: pw.BoxDecoration(
                color: darkBg,
                borderRadius: pw.BorderRadius.circular(8),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        '777 CRYPTO AUDITOR — AUDIT LEDGER',
                        style: pw.TextStyle(
                          color: primaryColor,
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Partner: $partnerName | Exported: $nowStr',
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 8),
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
              // Summary Statistics
              pw.Container(
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(8),
                  border: pw.Border.all(color: PdfColors.grey300),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCol('Total Audited', '${records.length}'),
                    _buildStatCol('Genuine Audits', '$genuineCount', color: PdfColors.green700),
                    _buildStatCol('Fraud / Flash Alerts', '$fraudCount', color: PdfColors.red700),
                    _buildStatCol('Wallet Matched', '$matchedCount', color: PdfColors.blue700),
                  ],
                ),
              ),
              pw.SizedBox(height: 14),

              // Ledger Table
              pw.Table(
                border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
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
                          r.receivedInAdminWallet ? 'YOUR WALLET' : 'EXTERNAL',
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
          text: '777 Crypto Auditor — Complete Audit Ledger Statement ($nowStr)',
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
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          color: PdfColors.grey100,
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey800,
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: isHighlight ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: isHighlight ? PdfColors.green800 : PdfColors.black,
                  ),
                ),
              ),
              if (badge != null)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: pw.BoxDecoration(
                    color: badge == 'ADMIN WALLET' ? PdfColors.green100 : PdfColors.amber100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Text(
                    badge,
                    style: pw.TextStyle(
                      fontSize: 7,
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
          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold, color: color),
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ],
    );
  }

  static pw.Widget _buildHeaderCell(String text) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {bool isBold = false, PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? PdfColors.black,
        ),
      ),
    );
  }
}
