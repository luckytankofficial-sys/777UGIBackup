import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import '../core/models/network_model.dart';
import 'wallet_sync_service.dart';

class BlockchainService {
  // Base58 Alphabet for Tron & Solana
  static const String _base58Alphabet =
      '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

  static String encodeBase58(Uint8List bytes) {
    if (bytes.isEmpty) return '';
    
    // Count leading zeros
    int zeros = 0;
    while (zeros < bytes.length && bytes[zeros] == 0) {
      zeros++;
    }

    // Convert to big integer representation
    BigInt value = BigInt.zero;
    for (int byte in bytes) {
      value = (value << 8) | BigInt.from(byte);
    }

    String result = '';
    while (value > BigInt.zero) {
      final rem = (value % BigInt.from(58)).toInt();
      value = value ~/ BigInt.from(58);
      result = _base58Alphabet[rem] + result;
    }

    return ('1' * zeros) + result;
  }

  static String tronHexToBase58(String hexAddress) {
    try {
      String cleanHex = hexAddress.replaceAll('0x', '');
      if (!cleanHex.startsWith('41') && cleanHex.length == 40) {
        cleanHex = '41$cleanHex';
      }
      final bytes = <int>[];
      for (int i = 0; i < cleanHex.length; i += 2) {
        bytes.add(int.parse(cleanHex.substring(i, i + 2), radix: 16));
      }

      // Checksum = double sha256
      final hash1 = sha256.convert(bytes);
      final hash2 = sha256.convert(hash1.bytes);
      final checksum = hash2.bytes.sublist(0, 4);

      final fullBytes = Uint8List.fromList([...bytes, ...checksum]);
      return encodeBase58(fullBytes);
    } catch (_) {
      return hexAddress;
    }
  }

  // --- EVM Verification ---
  static Future<VerificationResult> verifyEvm({
    required Network network,
    required String txHash,
    String? walletAddress,
  }) async {
    final cleanTxHash = txHash.trim();
    final normalizedWallet = walletAddress?.trim().toLowerCase() ?? '';
    final rpcUrls = [network.rpcUrl, ...network.fallbackRpcUrls];

    dynamic lastError;

    for (final rpc in rpcUrls) {
      try {
        final client = http.Client();

        // 1. Fetch Balances if wallet provided
        String? nativeBalance;
        String? usdtBalance;

        if (normalizedWallet.isNotEmpty && normalizedWallet.startsWith('0x')) {
          try {
            // Native balance
            final balRes = await client.post(
              Uri.parse(rpc),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'jsonrpc': '2.0',
                'method': 'eth_getBalance',
                'params': [normalizedWallet, 'latest'],
                'id': 1
              }),
            );
            if (balRes.statusCode == 200) {
              final balData = jsonDecode(balRes.body);
              if (balData['result'] != null) {
                final wei = BigInt.parse(balData['result'].toString().replaceFirst('0x', ''), radix: 16);
                nativeBalance = (wei / BigInt.from(10).pow(18)).toStringAsFixed(6);
              }
            }

            // USDT balance (ERC20 balanceOf)
            final cleanAddr = normalizedWallet.replaceFirst('0x', '').padLeft(64, '0');
            final dataCall = '0x70a08231$cleanAddr';
            final usdtRes = await client.post(
              Uri.parse(rpc),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'jsonrpc': '2.0',
                'method': 'eth_call',
                'params': [
                  {'to': network.usdtAddress, 'data': dataCall},
                  'latest'
                ],
                'id': 2
              }),
            );
            if (usdtRes.statusCode == 200) {
              final uData = jsonDecode(usdtRes.body);
              if (uData['result'] != null && uData['result'] != '0x') {
                final usdtRaw = BigInt.parse(uData['result'].toString().replaceFirst('0x', ''), radix: 16);
                final decimals = network.id == 'ethereum' ? 6 : 18;
                usdtBalance = (usdtRaw / BigInt.from(10).pow(decimals)).toStringAsFixed(4);
              }
            }
          } catch (_) {}
        }

        // 2. Fetch Tx and Receipt
        final txRes = await client.post(
          Uri.parse(rpc),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'jsonrpc': '2.0',
            'method': 'eth_getTransactionByHash',
            'params': [cleanTxHash],
            'id': 3
          }),
        );

        final receiptRes = await client.post(
          Uri.parse(rpc),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'jsonrpc': '2.0',
            'method': 'eth_getTransactionReceipt',
            'params': [cleanTxHash],
            'id': 4
          }),
        );

        if (txRes.statusCode == 200 && receiptRes.statusCode == 200) {
          final txJson = jsonDecode(txRes.body);
          final receiptJson = jsonDecode(receiptRes.body);

          final tx = txJson['result'];
          final receipt = receiptJson['result'];

          if (tx == null || receipt == null) {
            return VerificationResult(
              status: TransactionStatus.notFound,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: '',
              from: '',
              to: '',
              blockNumber: 0,
              fee: '0',
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction not found on ${network.name}',
            );
          }

          final statusHex = receipt['status'];
          if (statusHex == '0x0') {
            return VerificationResult(
              status: TransactionStatus.failed,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: network.nativeCurrency.symbol,
              from: tx['from'] ?? '',
              to: tx['to'] ?? '',
              blockNumber: int.tryParse((receipt['blockNumber'] ?? '0').replaceFirst('0x', ''), radix: 16) ?? 0,
              fee: '0',
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction failed on chain',
            );
          }

          // Fee calculation
          String fee = '0';
          try {
            final gasUsed = BigInt.parse((receipt['gasUsed'] ?? '0').replaceFirst('0x', ''), radix: 16);
            final gasPrice = BigInt.parse((receipt['effectiveGasPrice'] ?? tx['gasPrice'] ?? '0').replaceFirst('0x', ''), radix: 16);
            final totalFee = gasUsed * gasPrice;
            fee = (totalFee / BigInt.from(10).pow(18)).toStringAsFixed(8);
          } catch (_) {}

          String from = tx['from'] ?? '';
          String to = tx['to'] ?? '';
          String amount = '0';
          String symbol = network.nativeCurrency.symbol;
          String? contractAddress;
          bool isContractWhitelisted = true;
          String? contractWarning;

          final valueHex = tx['value'] ?? '0x0';
          final valueWei = BigInt.parse(valueHex.replaceFirst('0x', ''), radix: 16);

          // Prioritize ERC20 token transfer logs (USDT or other tokens)
          bool foundTokenLog = false;
          if (receipt['logs'] != null && (receipt['logs'] as List).isNotEmpty) {
            final logs = receipt['logs'] as List;
            bool foundOfficialUsdt = false;
            for (final log in logs) {
              final topics = log['topics'] as List?;
              if (topics != null && topics.isNotEmpty && topics[0] == '0xddf252ad1be2c89b69c2b068fc378daa952ba7f163c4a11628f55a4df523b3ef') {
                final logAddress = (log['address'] ?? '').toString();
                final logAddressLower = logAddress.toLowerCase();
                final isUsdt = logAddressLower == network.usdtAddress.toLowerCase();

                if (foundOfficialUsdt && !isUsdt) {
                  continue;
                }

                if (topics.length >= 3) {
                  from = '0x${topics[1].toString().substring(26)}';
                  to = '0x${topics[2].toString().substring(26)}';
                }
                final decimals = isUsdt ? (network.id == 'ethereum' ? 6 : 18) : 18;

                final dataStr = (log['data'] ?? '0x0').toString().replaceFirst('0x', '');
                final tokenRaw = BigInt.tryParse(dataStr, radix: 16) ?? BigInt.zero;
                amount = (tokenRaw / BigInt.from(10).pow(decimals)).toString();
                contractAddress = logAddress;
                foundTokenLog = true;

                if (isUsdt) {
                  symbol = 'USDT';
                  isContractWhitelisted = true;
                  contractWarning = null;
                  foundOfficialUsdt = true;
                } else {
                  symbol = 'ERC20';
                  isContractWhitelisted = false;
                  contractWarning = 'Token contract ($logAddress) is NOT the official Tether USDT contract (${network.usdtAddress}). Possible Fake/Flash USDT!';
                }

                if (normalizedWallet.isNotEmpty &&
                    (from.toLowerCase() == normalizedWallet || to.toLowerCase() == normalizedWallet)) {
                  if (isUsdt) break;
                }
              }
            }
          }

          // If no ERC20 token transfer, check for native ETH / BNB transfer
          if (!foundTokenLog) {
            symbol = network.nativeCurrency.symbol;
            if (valueWei > BigInt.zero) {
              amount = (valueWei / BigInt.from(10).pow(18)).toString();
              contractAddress = 'NATIVE';
              isContractWhitelisted = false; // Native is not USDT
              contractWarning = null;
            } else {
              contractAddress = 'CONTRACT_CALL';
              isContractWhitelisted = false;
              contractWarning = null;
            }
          }

          TransactionType txType = TransactionType.unrelated;
          if (normalizedWallet.isNotEmpty) {
            if (from.toLowerCase() == normalizedWallet) {
              txType = TransactionType.sent;
            } else if (to.toLowerCase() == normalizedWallet) {
              txType = TransactionType.received;
            }
          }

          return VerificationResult(
            status: TransactionStatus.valid,
            type: txType,
            amount: amount,
            symbol: symbol,
            from: from,
            to: to,
            blockNumber: int.tryParse((receipt['blockNumber'] ?? '0').replaceFirst('0x', ''), radix: 16) ?? 0,
            fee: fee,
            walletNativeBalance: nativeBalance,
            walletUsdtBalance: usdtBalance,
            isContractWhitelisted: isContractWhitelisted,
            contractAddress: contractAddress,
            contractWarning: contractWarning,
            networkId: network.id,
          );
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(lastError?.toString() ?? 'EVM connection failed');
  }

  // --- TRON Verification ---
  static Future<VerificationResult> verifyTron({
    required Network network,
    required String txHash,
    String? walletAddress,
  }) async {
    final cleanTxHash = txHash.trim();
    final normalizedWallet = walletAddress?.trim() ?? '';
    final rpcUrls = [network.rpcUrl, ...network.fallbackRpcUrls];

    dynamic lastError;

    for (final rpc in rpcUrls) {
      try {
        final client = http.Client();

        // 1. Fetch Balances if wallet provided
        String? nativeBalance;
        String? usdtBalance;

        if (normalizedWallet.isNotEmpty && normalizedWallet.startsWith('T')) {
          try {
            final accRes = await client.post(
              Uri.parse('$rpc/wallet/getaccount'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'address': normalizedWallet}),
            );
            if (accRes.statusCode == 200) {
              final acc = jsonDecode(accRes.body);
              final sun = acc['balance'] ?? 0;
              nativeBalance = (sun / 1e6).toStringAsFixed(4);
            }
          } catch (_) {}
        }

        // 2. Fetch Transaction and Info
        final txRes = await client.post(
          Uri.parse('$rpc/wallet/gettransactionbyid'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'value': cleanTxHash}),
        );

        final infoRes = await client.post(
          Uri.parse('$rpc/wallet/gettransactioninfobyid'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'value': cleanTxHash}),
        );

        if (txRes.statusCode == 200) {
          final tx = jsonDecode(txRes.body);
          if (tx == null || tx.isEmpty || tx['raw_data'] == null) {
            return VerificationResult(
              status: TransactionStatus.notFound,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: '',
              from: '',
              to: '',
              blockNumber: 0,
              fee: '0',
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction not found on Tron',
            );
          }

          final info = infoRes.statusCode == 200 ? jsonDecode(infoRes.body) : {};

          final contractRet = tx['ret']?[0]?['contractRet'];
          final isFailed = (contractRet != null && contractRet != 'SUCCESS') ||
              (info['receipt']?['result'] != null && info['receipt']?['result'] != 'SUCCESS');

          final feeNum = (info['fee'] ?? 0) / 1e6;
          final fee = feeNum.toStringAsFixed(6);

          if (isFailed) {
            return VerificationResult(
              status: TransactionStatus.failed,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: 'TRX',
              from: '',
              to: '',
              blockNumber: info['blockNumber'] ?? 0,
              fee: fee,
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction failed on Tron chain',
            );
          }

          String from = '';
          String to = '';
          String amount = '0';
          String symbol = 'TRX';
          String? contractAddress;
          bool isContractWhitelisted = true;
          String? contractWarning;

          final contracts = tx['raw_data']?['contract'] as List?;
          if (contracts != null && contracts.isNotEmpty) {
            final c = contracts[0];
            final type = c['type'];
            final val = c['parameter']?['value'] ?? {};

            if (type == 'TransferContract') {
              from = tronHexToBase58(val['owner_address'] ?? '');
              to = tronHexToBase58(val['to_address'] ?? '');
              amount = ((val['amount'] ?? 0) / 1e6).toString();
              symbol = 'TRX';
              contractAddress = 'NATIVE';
              isContractWhitelisted = false; // Native TRX is not USDT
            } else if (type == 'TriggerSmartContract') {
              from = tronHexToBase58(val['owner_address'] ?? '');
              final contractAddr = tronHexToBase58(val['contract_address'] ?? '');
              contractAddress = contractAddr;

              final isOfficial = contractAddr == network.usdtAddress;
              isContractWhitelisted = isOfficial;

              if (isOfficial) {
                symbol = 'USDT';
              } else {
                symbol = 'TRC20';
                contractWarning = 'Token contract ($contractAddr) is NOT the official TRC-20 Tether contract (${network.usdtAddress}). Possible Flash/Fake USDT!';
              }

              final data = (val['data'] ?? '').toString();
              if (data.startsWith('a9059cbb') && data.length >= 72) {
                final toHex = '41${data.substring(32, 72)}';
                to = tronHexToBase58(toHex);

                if (data.length >= 136) {
                  final amtHex = data.substring(72, 136);
                  final amtBig = BigInt.tryParse(amtHex, radix: 16) ?? BigInt.zero;
                  amount = (amtBig / BigInt.from(10).pow(6)).toString();
                }
              }
            }
          }

          TransactionType txType = TransactionType.unrelated;
          if (normalizedWallet.isNotEmpty) {
            if (from == normalizedWallet) {
              txType = TransactionType.sent;
            } else if (to == normalizedWallet) {
              txType = TransactionType.received;
            }
          }

          return VerificationResult(
            status: TransactionStatus.valid,
            type: txType,
            amount: amount,
            symbol: symbol,
            from: from,
            to: to,
            blockNumber: info['blockNumber'] ?? 0,
            fee: fee,
            walletNativeBalance: nativeBalance,
            walletUsdtBalance: usdtBalance,
            isContractWhitelisted: isContractWhitelisted,
            contractAddress: contractAddress,
            contractWarning: contractWarning,
            networkId: network.id,
          );
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(lastError?.toString() ?? 'Tron connection failed');
  }

  // --- SOLANA Verification ---
  static Future<VerificationResult> verifySolana({
    required Network network,
    required String txHash,
    String? walletAddress,
  }) async {
    final cleanTxHash = txHash.trim();
    final normalizedWallet = walletAddress?.trim() ?? '';
    final rpcUrls = [network.rpcUrl, ...network.fallbackRpcUrls];

    dynamic lastError;

    for (final rpc in rpcUrls) {
      try {
        final client = http.Client();

        String? nativeBalance;
        String? usdtBalance;

        // 1. Balances if wallet provided
        if (normalizedWallet.isNotEmpty) {
          try {
            final balRes = await client.post(
              Uri.parse(rpc),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'jsonrpc': '2.0',
                'method': 'getBalance',
                'params': [normalizedWallet],
                'id': 1
              }),
            );
            if (balRes.statusCode == 200) {
              final balData = jsonDecode(balRes.body);
              final lamports = balData['result']?['value'] ?? 0;
              nativeBalance = (lamports / 1e9).toStringAsFixed(4);
            }
          } catch (_) {}
        }

        // 2. Fetch Parsed Transaction
        final txRes = await client.post(
          Uri.parse(rpc),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'jsonrpc': '2.0',
            'method': 'getParsedTransaction',
            'params': [
              cleanTxHash,
              {'maxSupportedTransactionVersion': 0}
            ],
            'id': 2
          }),
        );

        if (txRes.statusCode == 200) {
          final resData = jsonDecode(txRes.body);
          final tx = resData['result'];

          if (tx == null || tx['meta'] == null) {
            return VerificationResult(
              status: TransactionStatus.notFound,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: '',
              from: '',
              to: '',
              blockNumber: 0,
              fee: '0',
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction not found on Solana',
            );
          }

          final meta = tx['meta'];
          final fee = ((meta['fee'] ?? 0) / 1e9).toStringAsFixed(6);

          if (meta['err'] != null) {
            return VerificationResult(
              status: TransactionStatus.failed,
              type: TransactionType.unrelated,
              amount: '0',
              symbol: 'SOL',
              from: '',
              to: '',
              blockNumber: tx['slot'] ?? 0,
              fee: fee,
              walletNativeBalance: nativeBalance,
              walletUsdtBalance: usdtBalance,
              error: 'Transaction failed on Solana chain',
            );
          }

          String from = '';
          String to = '';
          String amount = '0';
          String symbol = 'SOL';
          String? contractAddress;
          bool isContractWhitelisted = true;
          String? contractWarning;

          // Instructions check (native SOL transfer)
          final instructions = tx['transaction']?['message']?['instructions'] as List?;
          if (instructions != null) {
            for (final ix in instructions) {
              if (ix['program'] == 'system' && ix['parsed']?['type'] == 'transfer') {
                final info = ix['parsed']?['info'];
                from = info?['source'] ?? '';
                to = info?['destination'] ?? '';
                final lamports = info?['lamports'] ?? 0;
                amount = (lamports / 1e9).toString();
                symbol = 'SOL';
                contractAddress = 'NATIVE';
                isContractWhitelisted = false; // Native SOL is not USDT
                break;
              }
            }
          }

          // SPL Token transfer check (USDT)
          final postToken = meta['postTokenBalances'] as List?;
          final preToken = meta['preTokenBalances'] as List?;
          if (postToken != null && preToken != null) {
            for (final post in postToken) {
              final mint = post['mint']?.toString() ?? '';
              final idx = post['accountIndex'];
              final pre = preToken.firstWhere(
                (p) => p['accountIndex'] == idx,
                orElse: () => null,
              );
              final postAmt = (post['uiTokenAmount']?['uiAmount'] as num?)?.toDouble() ?? 0.0;
              final preAmt = (pre != null ? (pre['uiTokenAmount']?['uiAmount'] as num?)?.toDouble() : 0.0) ?? 0.0;
              final diff = postAmt - preAmt;

              if (diff.abs() > 0) {
                contractAddress = mint;
                final isOfficial = mint == network.usdtAddress;
                isContractWhitelisted = isOfficial;

                if (isOfficial) {
                  symbol = 'USDT';
                } else {
                  symbol = 'SPL';
                  contractWarning = 'Token mint ($mint) is NOT the official Solana USDT mint (${network.usdtAddress}). Possible Flash/Fake USDT!';
                }

                amount = diff.abs().toString();
                if (diff > 0) {
                  to = post['owner'] ?? '';
                } else {
                  from = post['owner'] ?? '';
                }
                if (isOfficial) break;
              }
            }
          }

          TransactionType txType = TransactionType.unrelated;
          if (normalizedWallet.isNotEmpty) {
            if (from == normalizedWallet) {
              txType = TransactionType.sent;
            } else if (to == normalizedWallet) {
              txType = TransactionType.received;
            }
          }

          return VerificationResult(
            status: TransactionStatus.valid,
            type: txType,
            amount: amount,
            symbol: symbol,
            from: from,
            to: to,
            blockNumber: tx['slot'] ?? 0,
            fee: fee,
            walletNativeBalance: nativeBalance,
            walletUsdtBalance: usdtBalance,
            isContractWhitelisted: isContractWhitelisted,
            contractAddress: contractAddress,
            contractWarning: contractWarning,
            networkId: network.id,
          );
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception(lastError?.toString() ?? 'Solana connection failed');
  }

  // --- Unified Multi-Chain Verification ---
  static Future<VerificationResult> verify({
    required String txHash,
    Map<String, String>? userWallets,
  }) async {
    final hash = txHash.trim();
    if (hash.isEmpty) {
      throw Exception('Please enter a transaction hash');
    }

    // Heuristics:
    // 0x + 64 hex = 66 chars => EVM (Ethereum / BSC)
    // 64 hex (without 0x) => Tron
    // 70 - 95 chars => Solana
    final checks = <Map<String, String>>[];

    final synced = WalletSyncService.currentWallets;
    final bep20 = (userWallets?['BEP20'] ?? userWallets?['bep20'] ?? userWallets?['bsc'] ?? synced['BEP20'] ?? '').trim();
    final erc20 = (userWallets?['ERC20'] ?? userWallets?['erc20'] ?? userWallets?['eth'] ?? synced['ERC20'] ?? '').trim();
    final trc20 = (userWallets?['TRC20'] ?? userWallets?['trc20'] ?? userWallets?['trx'] ?? synced['TRC20'] ?? '').trim();
    final sol = (userWallets?['SOL'] ?? userWallets?['sol'] ?? synced['SOL'] ?? '').trim();

    if (hash.startsWith('0x') && hash.length == 66) {
      checks.add({'networkId': 'bsc', 'wallet': bep20});
      checks.add({'networkId': 'ethereum', 'wallet': erc20});
    } else if (hash.length == 64 && !hash.startsWith('0x')) {
      checks.add({'networkId': 'tron', 'wallet': trc20});
    } else if (hash.length >= 70 && hash.length <= 95) {
      checks.add({'networkId': 'solana', 'wallet': sol});
    } else {
      // Fallback: test all compatible
      if (hash.startsWith('0x')) {
        checks.add({'networkId': 'bsc', 'wallet': bep20});
        checks.add({'networkId': 'ethereum', 'wallet': erc20});
      }
      if (hash.length == 64) {
        checks.add({'networkId': 'tron', 'wallet': trc20});
      }
      if (hash.length >= 65) {
        checks.add({'networkId': 'solana', 'wallet': sol});
      }
    }

    if (checks.isEmpty) {
      throw Exception('Unrecognized hash format. Expected EVM (0x + 64 hex), Tron (64 hex), or Solana signature.');
    }

    VerificationResult? bestResult;
    String? lastError;

    for (final check in checks) {
      final network = supportedNetworks.firstWhere((n) => n.id == check['networkId']);
      try {
        VerificationResult res;
        if (network.family == NetworkFamily.evm) {
          res = await verifyEvm(network: network, txHash: hash, walletAddress: check['wallet']);
        } else if (network.family == NetworkFamily.tron) {
          res = await verifyTron(network: network, txHash: hash, walletAddress: check['wallet']);
        } else {
          res = await verifySolana(network: network, txHash: hash, walletAddress: check['wallet']);
        }

        if (res.status != TransactionStatus.notFound) {
          return res;
        }
        bestResult = res;
      } catch (e) {
        lastError = e.toString();
      }
    }

    return bestResult ??
        VerificationResult(
          status: TransactionStatus.notFound,
          type: TransactionType.unrelated,
          amount: '0',
          symbol: '',
          from: '',
          to: '',
          blockNumber: 0,
          fee: '0',
          error: lastError ?? 'Transaction not found on scanned blockchains',
        );
  }

  // --- Balance Queries ---
  static Future<List<BalanceResult>> checkBalances(String address) async {
    final cleanAddr = address.trim();
    final results = <BalanceResult>[];

    if (cleanAddr.startsWith('0x') && cleanAddr.length == 42) {
      // EVM (Ethereum + BSC)
      for (final netId in ['ethereum', 'bsc']) {
        final net = supportedNetworks.firstWhere((n) => n.id == netId);
        try {
          final res = await verifyEvm(network: net, txHash: '', walletAddress: cleanAddr);
          results.add(BalanceResult(
            networkId: netId,
            nativeBalance: res.walletNativeBalance ?? '0',
            usdtBalance: res.walletUsdtBalance ?? '0',
          ));
        } catch (e) {
          results.add(BalanceResult(networkId: netId, nativeBalance: '0', usdtBalance: '0', error: e.toString()));
        }
      }
    } else if (cleanAddr.startsWith('T') && cleanAddr.length == 34) {
      // Tron
      final net = supportedNetworks.firstWhere((n) => n.id == 'tron');
      try {
        final res = await verifyTron(network: net, txHash: '', walletAddress: cleanAddr);
        results.add(BalanceResult(
          networkId: 'tron',
          nativeBalance: res.walletNativeBalance ?? '0',
          usdtBalance: res.walletUsdtBalance ?? '0',
        ));
      } catch (e) {
        results.add(BalanceResult(networkId: 'tron', nativeBalance: '0', usdtBalance: '0', error: e.toString()));
      }
    } else if (cleanAddr.length >= 32 && cleanAddr.length <= 44 && !cleanAddr.startsWith('0x')) {
      // Solana
      final net = supportedNetworks.firstWhere((n) => n.id == 'solana');
      try {
        final res = await verifySolana(network: net, txHash: '', walletAddress: cleanAddr);
        results.add(BalanceResult(
          networkId: 'solana',
          nativeBalance: res.walletNativeBalance ?? '0',
          usdtBalance: res.walletUsdtBalance ?? '0',
        ));
      } catch (e) {
        results.add(BalanceResult(networkId: 'solana', nativeBalance: '0', usdtBalance: '0', error: e.toString()));
      }
    } else {
      throw Exception('Unrecognized wallet address format');
    }

    return results;
  }
}
