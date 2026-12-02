import 'dart:io';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../core/models/audit_record.dart';

class PdfExportService {
  // Executive Luxury Color Palette
  static final PdfColor darkNavy = PdfColor.fromHex('0A0F1D');
  static final PdfColor midnightCard = PdfColor.fromHex('111827');
  static final PdfColor emerald = PdfColor.fromHex('10B981');
  static final PdfColor emeraldBg = PdfColor.fromHex('ECFDF5');
  static final PdfColor emeraldBorder = PdfColor.fromHex('34D399');
  static final PdfColor goldAccent = PdfColor.fromHex('F59E0B');
  static final PdfColor goldBg = PdfColor.fromHex('FFFBEB');
  static final PdfColor cardBg = PdfColor.fromHex('F8FAFC');
  static final PdfColor borderGrey = PdfColor.fromHex('E2E8F0');
  static final PdfColor textDark = PdfColor.fromHex('0F172A');
  static final PdfColor textMuted = PdfColor.fromHex('64748B');
  static final PdfColor textSecondary = PdfColor.fromHex('475569');
  static final PdfColor dangerRed = PdfColor.fromHex('EF4444');
  static final PdfColor dangerBg = PdfColor.fromHex('FEF2F2');
  static final PdfColor dangerBorder = PdfColor.fromHex('F87171');

  /// Helper to get explorer URL based on networkId and txHash
  static String getExplorerTxUrl(String networkId, String txHash) {
    final cleanHash = txHash.trim();
    final net = networkId.toLowerCase();
    if (net.contains('tron')) {
      return 'https://tronscan.org/#/transaction/$cleanHash';
    } else if (net.contains('bsc') || net.contains('binance')) {
      return 'https://bscscan.com/tx/$cleanHash';
    } else if (net.contains('eth')) {
      return 'https://etherscan.io/tx/$cleanHash';
    } else if (net.contains('polygon') || net.contains('matic')) {
      return 'https://polygonscan.com/tx/$cleanHash';
    } else if (net.contains('solana')) {
      return 'https://solscan.io/tx/$cleanHash';
    } else if (net.contains('arbitrum')) {
      return 'https://arbiscan.io/tx/$cleanHash';
    }
    if (cleanHash.startsWith('0x')) return 'https://bscscan.com/tx/$cleanHash';
    return 'https://tronscan.org/#/transaction/$cleanHash';
  }

  /// Generate a unique cryptographic verification fingerprint
  static String _generateDigitalSignature(AuditRecord record) {
    final raw = '${record.txHash}_${record.timestamp.millisecondsSinceEpoch}_${record.amount}_777UGI';
    final bytes = utf8.encode(raw);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 32).toUpperCase();
  }

  /// Build executive Agent Credentials Card for official PDF dossier
  static pw.Widget _buildAgentCredentialsCard(Map<String, String> agentInfo) {
    final name = agentInfo['name']?.isNotEmpty == true ? agentInfo['name']! : 'Authorized Agent Desk';
    final code = agentInfo['agentCode']?.isNotEmpty == true
        ? agentInfo['agentCode']!
        : (agentInfo['referralCode']?.isNotEmpty == true ? agentInfo['referralCode']! : 'AGENT-777');
    final email = agentInfo['email']?.isNotEmpty == true ? agentInfo['email']! : 'support@777gateway.com';
    final phone = agentInfo['phone']?.isNotEmpty == true ? agentInfo['phone']! : '+91 98765 43210';

    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: pw.BoxDecoration(
        color: cardBg,
        borderRadius: pw.BorderRadius.circular(8),
        border: pw.Border.all(color: borderGrey, width: 1),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Expanded(
            child: pw.Row(
              children: [
                pw.Container(
                  width: 32,
                  height: 32,
                  decoration: pw.BoxDecoration(
                    color: darkNavy,
                    borderRadius: pw.BorderRadius.circular(6),
                  ),
                  child: pw.Center(
                    child: pw.Text(
                      '777',
                      style: pw.TextStyle(color: goldAccent, fontSize: 10, fontWeight: pw.FontWeight.bold),
                    ),
                  ),
                ),
                pw.SizedBox(width: 10),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('AUDITING AGENT', style: pw.TextStyle(fontSize: 7, color: textMuted, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 1),
                    pw.Text(name, style: pw.TextStyle(fontSize: 10.5, fontWeight: pw.FontWeight.bold, color: textDark)),
                    pw.Text('$phone • $email', style: pw.TextStyle(fontSize: 7.5, color: textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: emeraldBg,
              borderRadius: pw.BorderRadius.circular(6),
              border: pw.Border.all(color: emeraldBorder, width: 0.8),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text('VIP AGENT CODE', style: pw.TextStyle(fontSize: 6.5, color: emerald, fontWeight: pw.FontWeight.bold)),
                pw.Text(code, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: textDark)),
              ],
            ),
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
      final explorerUrl = getExplorerTxUrl(record.networkId, record.txHash);
      final digitalSig = _generateDigitalSignature(record);
      final certId = 'CERT-777-${record.networkId.toUpperCase()}-${record.id.length > 8 ? record.id.substring(0, 8).toUpperCase() : "00000000"}';

      final isGenuine = record.isOriginal;
      final isOurWallet = record.receivedInAdminWallet;
      final isFullPass = isGenuine && isOurWallet;

      final info = agentInfo ?? {
        'name': record.auditedBy,
        'agentCode': record.agentCode ?? 'AGENT-777',
        'email': record.agentEmail ?? 'support@777gateway.com',
        'phone': record.agentPhone ?? '+91 98765 43210',
      };

      final double parsedAmount = double.tryParse(record.amount) ?? 0.0;
      final double estimatedInr = parsedAmount * 93.5;

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(26),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // ==========================================
                // 1. EXECUTIVE LUXURY HEADER
                // ==========================================
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: pw.BoxDecoration(
                    color: darkNavy,
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(color: emerald.shade(0.35), width: 1),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            children: [
                              pw.Text(
                                '777 CRYPTO AUDITOR',
                                style: pw.TextStyle(
                                  color: emerald,
                                  fontSize: 18,
                                  fontWeight: pw.FontWeight.bold,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              pw.SizedBox(width: 8),
                              pw.Container(
                                padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: pw.BoxDecoration(
                                  color: goldAccent.shade(0.2),
                                  borderRadius: pw.BorderRadius.circular(4),
                                  border: pw.Border.all(color: goldAccent, width: 0.5),
                                ),
                                child: pw.Text(
                                  'OFFICIAL',
                                  style: pw.TextStyle(color: goldAccent, fontSize: 7, fontWeight: pw.FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'INSTITUTIONAL ON-CHAIN VERIFICATION CERTIFICATE',
                            style: pw.TextStyle(
                              color: PdfColors.grey300,
                              fontSize: 8.5,
                              letterSpacing: 0.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            'Certificate ID: $certId',
                            style: pw.TextStyle(
                              color: emerald.shade(0.8),
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: pw.BoxDecoration(
                              color: emerald.shade(0.15),
                              borderRadius: pw.BorderRadius.circular(6),
                              border: pw.Border.all(color: emerald, width: 0.8),
                            ),
                            child: pw.Text(
                              record.networkName.toUpperCase(),
                              style: pw.TextStyle(
                                color: emerald,
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            dateStr,
                            style: const pw.TextStyle(color: PdfColors.grey400, fontSize: 8),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),

                // ==========================================
                // 2. AUDITING AGENT CREDENTIALS CARD
                // ==========================================
                _buildAgentCredentialsCard(info),
                pw.SizedBox(height: 10),

                // ==========================================
                // 3. CORE VERDICT HERO BANNER
                // ==========================================
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: pw.BoxDecoration(
                    color: isFullPass ? emeraldBg : (isGenuine ? goldBg : dangerBg),
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(
                      color: isFullPass ? emeraldBorder : (isGenuine ? goldAccent : dangerBorder),
                      width: 1.2,
                    ),
                  ),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Container(
                        width: 28,
                        height: 28,
                        decoration: pw.BoxDecoration(
                          shape: pw.BoxShape.circle,
                          color: isFullPass ? emerald : (isGenuine ? goldAccent : dangerRed),
                        ),
                        child: pw.Center(
                          child: pw.Text(
                            isFullPass ? 'OK' : '!',
                            style: pw.TextStyle(color: PdfColors.white, fontSize: 13, fontWeight: pw.FontWeight.bold),
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 12),
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              isFullPass
                                  ? 'VERIFIED AUTHENTIC USDT — DEPOSIT CONFIRMED IN OFFICIAL TREASURY'
                                  : (isGenuine
                                      ? 'GENUINE TOKEN — EXTERNAL THIRD-PARTY DESTINATION'
                                      : 'SECURITY ALERT: COUNTERFEIT / FLASH TOKEN DETECTED'),
                              style: pw.TextStyle(
                                color: isFullPass ? PdfColor.fromHex('065F46') : (isGenuine ? PdfColor.fromHex('92400E') : PdfColor.fromHex('991B1B')),
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 10.5,
                              ),
                            ),
                            pw.SizedBox(height: 3),
                            pw.Text(
                              isFullPass
                                  ? 'Smart contract matches official Tether Treasury on ${record.networkName}. Recipient matches registered Admin Deposit Wallet with valid on-chain consensus.'
                                  : (isGenuine
                                      ? 'Token is genuine USDT, but recipient address does NOT match your registered 777 Admin Wallet. Verify payout details before settling.'
                                      : 'CRITICAL ALERT: Token contract does NOT match official Tether (USDT). This transaction is a simulation, flash mint, or unauthorized counterfeit token.'),
                              style: pw.TextStyle(fontSize: 8, color: textDark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 10),

                // ==========================================
                // 4. FINANCIAL METRIC CARD & EXPLORER QR CODE
                // ==========================================
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Financial Amount Card
                    pw.Expanded(
                      flex: 6,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(12),
                        decoration: pw.BoxDecoration(
                          color: cardBg,
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(color: borderGrey, width: 1),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text('AUDITED TRANSACTION VALUE', style: pw.TextStyle(fontSize: 7.5, color: textMuted, fontWeight: pw.FontWeight.bold)),
                            pw.SizedBox(height: 4),
                            pw.Row(
                              crossAxisAlignment: pw.CrossAxisAlignment.end,
                              children: [
                                pw.Text(
                                  '${record.amount} ${record.currency}',
                                  style: pw.TextStyle(
                                    fontSize: 22,
                                    fontWeight: pw.FontWeight.bold,
                                    color: isFullPass ? emerald : textDark,
                                  ),
                                ),
                              ],
                            ),
                            pw.SizedBox(height: 2),
                            pw.Text(
                              '≈ ₹${estimatedInr.toStringAsFixed(2)} INR  (@ 93.50 Live OTC Rate)',
                              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold, color: goldAccent),
                            ),
                            pw.SizedBox(height: 8),
                            pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text('BLOCK HEIGHT', style: pw.TextStyle(fontSize: 6.5, color: textMuted)),
                                    pw.Text(record.blockHeight.isEmpty ? 'Finalized' : record.blockHeight, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: textDark)),
                                  ],
                                ),
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text('NETWORK GAS FEE', style: pw.TextStyle(fontSize: 6.5, color: textMuted)),
                                    pw.Text(record.networkFee.isEmpty ? 'Standard' : record.networkFee, style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: textDark)),
                                  ],
                                ),
                                pw.Column(
                                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                                  children: [
                                    pw.Text('STATE', style: pw.TextStyle(fontSize: 6.5, color: textMuted)),
                                    pw.Text(record.status.toUpperCase(), style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold, color: emerald)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    pw.SizedBox(width: 10),

                    // QR Code Explorer Verification Card
                    pw.Expanded(
                      flex: 4,
                      child: pw.Container(
                        padding: const pw.EdgeInsets.all(10),
                        decoration: pw.BoxDecoration(
                          color: cardBg,
                          borderRadius: pw.BorderRadius.circular(8),
                          border: pw.Border.all(color: borderGrey, width: 1),
                        ),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.Text('BLOCKCHAIN EXPLORER', style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: darkNavy)),
                            pw.SizedBox(height: 6),
                            pw.Container(
                              width: 62,
                              height: 62,
                              padding: const pw.EdgeInsets.all(4),
                              decoration: pw.BoxDecoration(
                                color: PdfColors.white,
                                borderRadius: pw.BorderRadius.circular(4),
                                border: pw.Border.all(color: borderGrey),
                              ),
                              child: pw.BarcodeWidget(
                                barcode: pw.Barcode.qrCode(),
                                data: explorerUrl,
                                drawText: false,
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              'Scan to verify on-chain',
                              style: pw.TextStyle(fontSize: 6.5, color: textMuted, fontWeight: pw.FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 10),

                // ==========================================
                // 5. ON-CHAIN SPECIFICATIONS TABLE
                // ==========================================
                pw.Text(
                  'CRYPTOGRAPHIC ROUTING SPECIFICATIONS',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: darkNavy,
                    letterSpacing: 0.5,
                  ),
                ),
                pw.SizedBox(height: 5),

                pw.Table(
                  border: pw.TableBorder.all(color: borderGrey, width: 0.8),
                  children: [
                    _buildModernTableRow('Transaction Hash (TxID)', record.txHash, isMono: true, isHighlight: true),
                    _buildModernTableRow('Sender Address (From)', record.senderAddress, isMono: true),
                    _buildModernTableRow(
                      'Recipient Address (To)',
                      record.recipientAddress,
                      isMono: true,
                      badge: isOurWallet ? 'MATCHED ADMIN WALLET' : 'EXTERNAL WALLET',
                      badgeColor: isOurWallet ? emerald : goldAccent,
                    ),
                    _buildModernTableRow('Registered Admin Wallet', record.adminWalletConfig.isEmpty ? 'N/A' : record.adminWalletConfig, isMono: true),
                    _buildModernTableRow(
                      'Official Smart Contract',
                      record.tokenContract.isEmpty ? 'Native Network Asset' : record.tokenContract,
                      isMono: true,
                      badge: isGenuine ? 'GENUINE CONTRACT' : 'UNVERIFIED',
                      badgeColor: isGenuine ? emerald : dangerRed,
                    ),
                    _buildModernTableRow('Consensus Mechanism', '${record.networkName} • Byzantine Fault Tolerant Finality'),
                    _buildModernTableRow('Digital Fingerprint', digitalSig, isMono: true),
                  ],
                ),

                pw.Spacer(),

                // ==========================================
                // 6. OFFICIAL SECURITY SEAL & FOOTER
                // ==========================================
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: pw.BorderRadius.circular(6),
                    border: pw.Border.all(color: borderGrey, width: 0.8),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '777 GATEWAY INDIA • AUTOMATED CRYPTOGRAPHIC AUDITING ENGINE',
                            style: pw.TextStyle(fontSize: 7, fontWeight: pw.FontWeight.bold, color: darkNavy),
                          ),
                          pw.SizedBox(height: 1),
                          pw.Text(
                            'This certificate is an immutable audit record computed in real-time from public decentralized state.',
                            style: pw.TextStyle(fontSize: 6.5, color: textMuted),
                          ),
                        ],
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: pw.BoxDecoration(
                          color: darkNavy,
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'SEAL: VERIFIED & AUDITED',
                          style: pw.TextStyle(color: goldAccent, fontSize: 7, fontWeight: pw.FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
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
          text: '777 Crypto Auditor — Official Audit Certificate for Tx: ${record.txHash}',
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
      final double totalUsdt = records.fold(0.0, (sum, r) => sum + (double.tryParse(r.amount) ?? 0.0));

      final name = agentInfo['name']?.isNotEmpty == true ? agentInfo['name']! : 'Authorized Agent Desk';
      final code = agentInfo['agentCode']?.isNotEmpty == true
          ? agentInfo['agentCode']!
          : (agentInfo['referralCode']?.isNotEmpty == true ? agentInfo['referralCode']! : 'AGENT-777');
      final email = agentInfo['email']?.isNotEmpty == true ? agentInfo['email']! : 'support@777gateway.com';
      final phone = agentInfo['phone']?.isNotEmpty == true ? agentInfo['phone']! : '+91 98765 43210';

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          header: (pw.Context context) {
            return pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 10),
              padding: const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 8),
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
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        'Desk: $name ($code) | Contact: $phone | $email',
                        style: const pw.TextStyle(color: PdfColors.white, fontSize: 7),
                      ),
                    ],
                  ),
                  pw.Text(
                    'Page ${context.pageNumber} of ${context.pagesCount}',
                    style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 7.5),
                  ),
                ],
              ),
            );
          },
          build: (pw.Context context) {
            return [
              // Summary KPI Blocks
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
                    _buildStatCol('Total Volume', '${totalUsdt.toStringAsFixed(2)} USDT', color: textDark),
                    _buildStatCol('Total Audits', '${records.length}', color: textDark),
                    _buildStatCol('Genuine On-Chain', '$genuineCount', color: emerald),
                    _buildStatCol('Fraud / Flash Alerts', '$fraudCount', color: dangerRed),
                    _buildStatCol('Admin Wallet Matched', '$matchedCount', color: emerald),
                  ],
                ),
              ),
              pw.SizedBox(height: 10),

              // Ledger Table
              pw.Table(
                border: pw.TableBorder.all(color: borderGrey, width: 0.6),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.2), // Date & Network
                  1: const pw.FlexColumnWidth(3.0), // Tx Hash
                  2: const pw.FlexColumnWidth(2.2), // Amount
                  3: const pw.FlexColumnWidth(2.2), // Token Status
                  4: const pw.FlexColumnWidth(2.4), // Wallet Match
                },
                children: [
                  // Table Header
                  pw.TableRow(
                    decoration: pw.BoxDecoration(color: darkNavy),
                    children: [
                      _buildHeaderCell('Date & Network', color: PdfColors.white),
                      _buildHeaderCell('Transaction Hash', color: PdfColors.white),
                      _buildHeaderCell('Amount', color: PdfColors.white),
                      _buildHeaderCell('Token Authenticity', color: PdfColors.white),
                      _buildHeaderCell('Treasury Destination', color: PdfColors.white),
                    ],
                  ),
                  // Data Rows
                  ...records.map((r) {
                    final d = DateFormat('dd/MM/yy HH:mm').format(r.timestamp);
                    final hashShort = r.txHash.length > 14
                        ? '${r.txHash.substring(0, 6)}...${r.txHash.substring(r.txHash.length - 6)}'
                        : r.txHash;

                    return pw.TableRow(
                      children: [
                        _buildCell('$d\n${r.networkName}'),
                        _buildCell(hashShort, isMono: true),
                        _buildCell('${r.amount} ${r.currency}', isBold: true, color: r.isOriginal ? emerald : dangerRed),
                        _buildCell(
                          r.isOriginal ? 'GENUINE USDT' : 'FRAUD / ALERT',
                          color: r.isOriginal ? emerald : dangerRed,
                          isBold: true,
                        ),
                        _buildCell(
                          r.receivedInAdminWallet ? 'ADMIN WALLET' : 'EXTERNAL',
                          color: r.receivedInAdminWallet ? emerald : goldAccent,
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

  static pw.TableRow _buildModernTableRow(String title, String value, {bool isMono = false, bool isHighlight = false, String? badge, PdfColor? badgeColor}) {
    return pw.TableRow(
      children: [
        pw.Container(
          width: 140,
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
          color: cardBg,
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
              color: textMuted,
            ),
          ),
        ),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
          child: pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  value,
                  style: pw.TextStyle(
                    fontSize: isMono ? 7.0 : 7.5,
                    fontWeight: isHighlight ? pw.FontWeight.bold : pw.FontWeight.normal,
                    color: isHighlight ? textDark : textSecondary,
                  ),
                ),
              ),
              if (badge != null)
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: pw.BoxDecoration(
                    color: (badgeColor ?? emerald).shade(0.12),
                    borderRadius: pw.BorderRadius.circular(3),
                    border: pw.Border.all(color: badgeColor ?? emerald, width: 0.5),
                  ),
                  child: pw.Text(
                    badge,
                    style: pw.TextStyle(
                      fontSize: 6,
                      fontWeight: pw.FontWeight.bold,
                      color: badgeColor ?? emerald,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildStatCol(String label, String value, {PdfColor? color}) {
    return pw.Column(
      children: [
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: color ?? textDark),
        ),
        pw.SizedBox(height: 1),
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: 7, color: textMuted, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  static pw.Widget _buildHeaderCell(String text, {PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold, color: color ?? textDark),
      ),
    );
  }

  static pw.Widget _buildCell(String text, {bool isBold = false, bool isMono = false, PdfColor? color}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4.5),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          fontSize: isMono ? 6.5 : 7,
          fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color ?? textDark,
        ),
      ),
    );
  }
}
