import { TronWeb } from "tronweb";
import { Network } from "../networks";
import { VerificationResult, TransactionType, TransactionStatus } from "../verifier";

export async function verifyTronTransaction(
  network: Network,
  walletAddress: string,
  txHash: string
): Promise<VerificationResult> {
  const rpcUrls = [network.rpcUrl, ...(network.fallbackRpcUrls || [])];
  const cleanTxHash = txHash.trim();
  const trimmedWallet = walletAddress ? walletAddress.trim() : "";

  let lastError: any = null;

  for (const rpcUrl of rpcUrls) {
    try {
      const tronWeb = new TronWeb({
        fullHost: rpcUrl,
      });

      const isValidWallet = trimmedWallet ? tronWeb.isAddress(trimmedWallet) : false;

      // 1. Fetch Balances if valid wallet provided
      let walletNativeBalance: string | undefined = undefined;
      let walletUsdtBalance: string | undefined = undefined;

      if (isValidWallet) {
        try {
          const nativeBalPromise = tronWeb.trx.getBalance(trimmedWallet).catch(() => 0);
          let usdtBalStr = "0";
          try {
            tronWeb.setAddress(trimmedWallet);
            const contract = await tronWeb.contract().at(network.usdtAddress);
            const usdtBal = await contract.balanceOf(trimmedWallet).call();
            usdtBalStr = (Number(BigInt(usdtBal.toString())) / 1e6).toString();
          } catch (e) {
            // Ignore USDT balance error
          }
          const nativeBal = await nativeBalPromise;
          walletNativeBalance = (nativeBal / 1e6).toString();
          walletUsdtBalance = usdtBalStr;
        } catch (e) {
          console.warn("Could not fetch Tron balances:", e);
        }
      }

      // 2. Fetch Transaction & Transaction Info
      const [tx, info] = await Promise.all([
        tronWeb.trx.getTransaction(cleanTxHash).catch(() => null),
        tronWeb.trx.getTransactionInfo(cleanTxHash).catch(() => null),
      ]);

      if (!tx || !info || Object.keys(info).length === 0) {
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

      // Check status: in Tron, check both tx.ret and info.receipt
      const contractRet = tx.ret?.[0]?.contractRet;
      const receiptResult = info.receipt?.result;
      const isFailed = (contractRet && contractRet !== "SUCCESS") || (receiptResult && receiptResult !== "SUCCESS");

      const fee = ((info.fee || 0) / 1e6).toString();

      if (isFailed) {
        return {
          status: "FAILED",
          type: "UNRELATED",
          amount: "0",
          symbol: network.nativeCurrency.symbol,
          from: "",
          to: "",
          blockNumber: info.blockNumber || 0,
          fee,
          walletNativeBalance,
          walletUsdtBalance,
          error: "Transaction failed on chain",
        };
      }

      let from = "";
      let to = "";
      let amount = "0";
      let symbol = network.nativeCurrency.symbol;
      let contractAddress: string | undefined = undefined;
      let isContractWhitelisted: boolean = true;
      let contractWarning: string | undefined = undefined;

      if (tx.raw_data && tx.raw_data.contract && tx.raw_data.contract.length > 0) {
        const contractInfo = tx.raw_data.contract[0];
        const val = contractInfo.parameter.value as any;

        if (contractInfo.type === "TransferContract") {
          from = tronWeb.address.fromHex(val.owner_address);
          to = tronWeb.address.fromHex(val.to_address);
          amount = (val.amount / 1e6).toString();
          contractAddress = "NATIVE";
          isContractWhitelisted = true;
        } else if (contractInfo.type === "TriggerSmartContract") {
          from = tronWeb.address.fromHex(val.owner_address);
          const calledContract = tronWeb.address.fromHex(val.contract_address);
          contractAddress = calledContract;

          const isOfficialUsdt = calledContract === network.usdtAddress;
          isContractWhitelisted = isOfficialUsdt;

          if (isOfficialUsdt) {
            symbol = "USDT";
          } else {
            symbol = "TRC20";
            contractWarning = `Token contract (${calledContract}) is NOT the official TRC-20 Tether contract (${network.usdtAddress}). Possible Flash/Fake USDT!`;
          }

          const data: string = val.data || "";
          // TRC20 transfer selector: a9059cbb (4 bytes) + 32 bytes toAddress + 32 bytes amount
          if (data.startsWith("a9059cbb") && data.length >= 72) {
            // The 20-byte address occupies the last 40 hex chars of the 64-char parameter (indices 32..72)
            const toAddressHex = "41" + data.slice(32, 72);
            try {
              to = tronWeb.address.fromHex(toAddressHex);
            } catch (e) {
              to = "Unknown";
            }

            if (data.length >= 136) {
              try {
                const amountHex = data.slice(72, 136);
                const amountBig = BigInt("0x" + amountHex);
                amount = (Number(amountBig) / 1e6).toString();
              } catch (e) {
                amount = "0";
              }
            }
          }
        }
      }

      let txType: TransactionType = "UNRELATED";
      if (isValidWallet) {
        if (from === trimmedWallet) {
          txType = "SENT";
        } else if (to === trimmedWallet) {
          txType = "RECEIVED";
        }
      }

      const status: TransactionStatus = "VALID";

      return {
        status,
        type: txType,
        amount,
        symbol,
        from,
        to,
        blockNumber: info.blockNumber || 0,
        fee,
        walletNativeBalance,
        walletUsdtBalance,
        isContractWhitelisted,
        contractAddress,
        contractWarning,
      };

    } catch (error: any) {
      console.error(`Tron Verification Error with RPC ${rpcUrl}:`, error);
      lastError = error;
    }
  }

  throw new Error(lastError?.message || "Failed to fetch transaction details from Tron RPCs");
}
