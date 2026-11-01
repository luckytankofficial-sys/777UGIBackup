import { ethers } from "ethers";
import { Network } from "../networks";
import { VerificationResult, TransactionType, TransactionStatus } from "../verifier";

const ERC20_ABI = [
  "event Transfer(address indexed from, address indexed to, uint256 value)",
  "function balanceOf(address owner) view returns (uint256)"
];

export async function verifyEvmTransaction(
  network: Network,
  walletAddress: string,
  txHash: string
): Promise<VerificationResult> {
  const rpcUrls = [network.rpcUrl, ...(network.fallbackRpcUrls || [])];
  const normalizedWallet = walletAddress && ethers.isAddress(walletAddress.trim())
    ? walletAddress.trim().toLowerCase()
    : "";

  let lastError: any = null;

  for (const rpcUrl of rpcUrls) {
    try {
      const provider = new ethers.JsonRpcProvider(rpcUrl);

      // 1. Fetch Balances safely if a valid wallet address was provided
      let walletNativeBalance: string | undefined = undefined;
      let walletUsdtBalance: string | undefined = undefined;

      if (normalizedWallet) {
        try {
          const nativeBalancePromise = provider.getBalance(normalizedWallet).catch(() => BigInt(0));
          const usdtContract = new ethers.Contract(network.usdtAddress, ERC20_ABI, provider);
          const usdtBalancePromise = usdtContract.balanceOf(normalizedWallet).catch(() => BigInt(0));

          const [nativeBal, usdtBal] = await Promise.all([nativeBalancePromise, usdtBalancePromise]);
          walletNativeBalance = ethers.formatEther(nativeBal);
          const usdtDecimals = network.id === "ethereum" ? 6 : 18;
          walletUsdtBalance = ethers.formatUnits(usdtBal, usdtDecimals);
        } catch (e) {
          console.warn("Could not fetch wallet balances for EVM:", e);
        }
      }

      // 2. Fetch Transaction and Receipt
      const cleanTxHash = txHash.trim();
      const [tx, receipt] = await Promise.all([
        provider.getTransaction(cleanTxHash).catch(() => null),
        provider.getTransactionReceipt(cleanTxHash).catch(() => null),
      ]);

      if (!tx || !receipt) {
        return {
          status: "NOT_FOUND",
          type: "UNRELATED",
          amount: "0",
          symbol: "",
          from: "",
          to: "",
          blockNumber: 0,
          fee: "0",
          walletNativeBalance,
          walletUsdtBalance,
          error: "Transaction not found on this network",
        };
      }

      // Safe Gas Fee Calculation (Supports EIP-1559 and legacy gasPrice)
      let fee = "0";
      try {
        if (receipt.fee) {
          fee = ethers.formatEther(receipt.fee);
        } else if (receipt.gasPrice) {
          fee = ethers.formatEther(receipt.gasUsed * receipt.gasPrice);
        } else if ((receipt as any).effectiveGasPrice) {
          fee = ethers.formatEther(receipt.gasUsed * (receipt as any).effectiveGasPrice);
        }
      } catch (e) {
        fee = "0";
      }

      if (receipt.status === 0) {
        return {
          status: "FAILED",
          type: "UNRELATED",
          amount: "0",
          symbol: network.nativeCurrency.symbol,
          from: tx.from || "",
          to: tx.to || "",
          blockNumber: tx.blockNumber || 0,
          fee,
          walletNativeBalance,
          walletUsdtBalance,
          error: "Transaction failed on chain",
        };
      }

      let from = tx.from ? tx.from : "";
      let to = tx.to ? tx.to : "";
      let amount = "0";
      let symbol = network.nativeCurrency.symbol;
      let contractAddress: string | undefined = undefined;
      let isContractWhitelisted: boolean = true;
      let contractWarning: string | undefined = undefined;

      const usdtDecimals = network.id === "ethereum" ? 6 : 18;

      if (tx.value > BigInt(0)) {
        amount = ethers.formatEther(tx.value);
        contractAddress = "NATIVE";
        isContractWhitelisted = true;
      } else if (receipt.logs && receipt.logs.length > 0) {
        const iface = new ethers.Interface(ERC20_ABI);
        let foundOfficialUsdt = false;
        for (const log of receipt.logs) {
          try {
            const parsedLog = iface.parseLog(log);
            if (parsedLog && parsedLog.name === "Transfer") {
              const logFrom = parsedLog.args[0];
              const logTo = parsedLog.args[1];
              const logContract = log.address.toLowerCase();
              const officialUsdt = network.usdtAddress.toLowerCase();
              const isUsdt = logContract === officialUsdt;
              const decimals = isUsdt ? usdtDecimals : 18;
              
              if (foundOfficialUsdt && !isUsdt) {
                continue;
              }

              from = logFrom;
              to = logTo;
              amount = ethers.formatUnits(parsedLog.args[2], decimals);
              contractAddress = log.address;

              if (isUsdt) {
                symbol = "USDT";
                isContractWhitelisted = true;
                contractWarning = undefined;
                foundOfficialUsdt = true;
              } else {
                symbol = "ERC20";
                isContractWhitelisted = false;
                contractWarning = `Token contract (${log.address}) is NOT the official Tether USDT contract (${network.usdtAddress}). Possible Fake/Flash token!`;
              }

              // If wallet was provided and matches this transfer, prioritize it
              if (normalizedWallet && (logFrom.toLowerCase() === normalizedWallet || logTo.toLowerCase() === normalizedWallet)) {
                if (isUsdt) break;
              }
            }
          } catch (e) {
            continue;
          }
        }
      }

      // Determine relationship to configured wallet
      let txType: TransactionType = "UNRELATED";
      if (normalizedWallet) {
        if (from.toLowerCase() === normalizedWallet) {
          txType = "SENT";
        } else if (to.toLowerCase() === normalizedWallet) {
          txType = "RECEIVED";
        }
      }

      // If the transaction succeeded on chain, status is VALID
      const status: TransactionStatus = "VALID";

      return {
        status,
        type: txType,
        amount,
        symbol,
        from,
        to,
        blockNumber: receipt.blockNumber,
        fee,
        walletNativeBalance,
        walletUsdtBalance,
        isContractWhitelisted,
        contractAddress,
        contractWarning,
      };

    } catch (error: any) {
      console.error(`EVM Verification Error with RPC ${rpcUrl}:`, error);
      lastError = error;
      // Try next fallback RPC
    }
  }

  throw new Error(lastError?.message || "Failed to fetch transaction details from EVM RPCs");
}
