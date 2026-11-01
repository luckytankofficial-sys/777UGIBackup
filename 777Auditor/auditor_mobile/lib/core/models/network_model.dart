enum NetworkFamily { evm, solana, tron }

enum TransactionStatus { valid, invalid, failed, notFound }

enum TransactionType { received, sent, unrelated }

class NetworkCurrency {
  final String name;
  final String symbol;
  final int decimals;

  const NetworkCurrency({
    required this.name,
    required this.symbol,
    required this.decimals,
  });
}

class Network {
  final String id;
  final String name;
  final NetworkFamily family;
  final String rpcUrl;
  final List<String> fallbackRpcUrls;
  final String explorerUrl;
  final NetworkCurrency nativeCurrency;
  final String usdtAddress;

  const Network({
    required this.id,
    required this.name,
    required this.family,
    required this.rpcUrl,
    required this.fallbackRpcUrls,
    required this.explorerUrl,
    required this.nativeCurrency,
    required this.usdtAddress,
  });
}

class VerificationResult {
  final TransactionStatus status;
  final TransactionType type;
  final String amount;
  final String symbol;
  final String from;
  final String to;
  final int blockNumber;
  final String fee;
  final String? walletNativeBalance;
  final String? walletUsdtBalance;
  final String? error;
  final bool? isContractWhitelisted;
  final String? contractAddress;
  final String? contractWarning;
  final String? networkId;

  VerificationResult({
    required this.status,
    required this.type,
    required this.amount,
    required this.symbol,
    required this.from,
    required this.to,
    required this.blockNumber,
    required this.fee,
    this.walletNativeBalance,
    this.walletUsdtBalance,
    this.error,
    this.isContractWhitelisted,
    this.contractAddress,
    this.contractWarning,
    this.networkId,
  });
}

class BalanceResult {
  final String networkId;
  final String nativeBalance;
  final String usdtBalance;
  final String? error;

  BalanceResult({
    required this.networkId,
    required this.nativeBalance,
    required this.usdtBalance,
    this.error,
  });
}

final List<Network> supportedNetworks = [
  const Network(
    id: "ethereum",
    name: "Ethereum Mainnet",
    family: NetworkFamily.evm,
    rpcUrl: "https://ethereum-rpc.publicnode.com",
    fallbackRpcUrls: [
      "https://cloudflare-eth.com",
      "https://eth.drpc.org",
      "https://rpc.ankr.com/eth"
    ],
    explorerUrl: "https://etherscan.io",
    nativeCurrency: NetworkCurrency(name: "Ether", symbol: "ETH", decimals: 18),
    usdtAddress: "0xdac17f958d2ee523a2206206994597c13d831ec7",
  ),
  const Network(
    id: "bsc",
    name: "BNB Smart Chain",
    family: NetworkFamily.evm,
    rpcUrl: "https://bsc.publicnode.com",
    fallbackRpcUrls: [
      "https://bsc-dataseed.binance.org/",
      "https://bsc-dataseed1.defibit.io/",
      "https://bsc-dataseed1.ninicoin.io/"
    ],
    explorerUrl: "https://bscscan.com",
    nativeCurrency: NetworkCurrency(name: "BNB", symbol: "BNB", decimals: 18),
    usdtAddress: "0x55d398326f99059fF775485246999027B3197955",
  ),
  const Network(
    id: "solana",
    name: "Solana Mainnet",
    family: NetworkFamily.solana,
    rpcUrl: "https://solana-rpc.publicnode.com",
    fallbackRpcUrls: [
      "https://api.mainnet-beta.solana.com",
      "https://rpc.ankr.com/solana"
    ],
    explorerUrl: "https://solscan.io",
    nativeCurrency: NetworkCurrency(name: "Solana", symbol: "SOL", decimals: 9),
    usdtAddress: "Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB",
  ),
  const Network(
    id: "tron",
    name: "Tron Mainnet",
    family: NetworkFamily.tron,
    rpcUrl: "https://api.trongrid.io",
    fallbackRpcUrls: [
      "https://api.tronstack.io"
    ],
    explorerUrl: "https://tronscan.org/#",
    nativeCurrency: NetworkCurrency(name: "Tron", symbol: "TRX", decimals: 6),
    usdtAddress: "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t",
  ),
];
