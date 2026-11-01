import { Connection, PublicKey, ParsedTransactionWithMeta, ParsedInstruction } from "@solana/web3.js";
import { Network } from "../networks";
import { VerificationResult, TransactionType, TransactionStatus } from "../verifier";

export async function verifySolanaTransaction(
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
      const connection = new Connection(rpcUrl, {
        commitment: "confirmed",
        confirmTransactionInitialTimeout: 15000,
      });

      // 1. Fetch Balances if valid wallet provided
      let walletNativeBalance: string | undefined = undefined;
      let walletUsdtBalance: string | undefined = undefined;

      let pubKey: PublicKey | null = null;
      if (trimmedWallet) {
        try {
          pubKey = new PublicKey(trimmedWallet);
        } catch (e) {
          pubKey = null;
        }
      }

      if (pubKey) {
        try {
          const nativeBalPromise = connection.getBalance(pubKey).catch(() => 0);
          const usdtMint = new PublicKey(network.usdtAddress);
          const usdtTokenAccountsPromise = connection
            .getParsedTokenAccountsByOwner(pubKey, { mint: usdtMint })
            .catch(() => ({ value: [] }));

          const [nativeBal, tokenAccounts] = await Promise.all([
            nativeBalPromise,
            usdtTokenAccountsPromise,
          ]);

          walletNativeBalance = (nativeBal / 1e9).toString();
          if (tokenAccounts.value.length > 0) {
            walletUsdtBalance =
              tokenAccounts.value[0].account.data.parsed.info.tokenAmount.uiAmountString;
          } else {
            walletUsdtBalance = "0";
          }
        } catch (e) {
          console.warn("Could not fetch Solana wallet balances:", e);
        }
      }

      // 2. Fetch Transaction
      const tx = await connection.getParsedTransaction(cleanTxHash, {
        maxSupportedTransactionVersion: 0,
      });

      if (!tx || !tx.meta) {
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

      const fee = (tx.meta.fee / 1e9).toString();

      if (tx.meta.err) {
        return {
          status: "FAILED",
          type: "UNRELATED",
          amount: "0",
          symbol: network.nativeCurrency.symbol,
          from: "",
          to: "",
          blockNumber: tx.slot,
          fee,
          walletNativeBalance,
          walletUsdtBalance,
          error: "Transaction failed on chain",
        };
      }

      let txType: TransactionType = "UNRELATED";
      let amount = "0";
      let symbol = network.nativeCurrency.symbol;
      let from = "";
      let to = "";
      let contractAddress: string | undefined = undefined;
      let isContractWhitelisted: boolean = true;
      let contractWarning: string | undefined = undefined;

      // Check System Program (SOL) transfers
      if (tx.transaction.message.instructions.length > 0) {
        for (const ix of tx.transaction.message.instructions) {
          if ("parsed" in ix && ix.program === "system" && ix.parsed.type === "transfer") {
            const info = ix.parsed.info;
            from = info.source;
            to = info.destination;
            amount = (info.lamports / 1e9).toString();
            symbol = "SOL";
            contractAddress = "NATIVE";
            isContractWhitelisted = true;

            if (trimmedWallet && (from === trimmedWallet || to === trimmedWallet)) {
              break;
            }
          }
        }
      }

      // Check SPL Token (USDT) transfers via token balances
      if (tx.meta.preTokenBalances && tx.meta.postTokenBalances) {
        for (const post of tx.meta.postTokenBalances) {
          const pre = tx.meta.preTokenBalances.find(
            (p) => p.accountIndex === post.accountIndex
          );
          const postAmt = post.uiTokenAmount.uiAmount || 0;
          const preAmt = pre?.uiTokenAmount.uiAmount || 0;
          const diff = postAmt - preAmt;

          if (Math.abs(diff) > 0) {
            contractAddress = post.mint;
            const isOfficialUsdt = post.mint === network.usdtAddress;
            isContractWhitelisted = isOfficialUsdt;

            if (isOfficialUsdt) {
              symbol = "USDT";
            } else {
              symbol = "SPL";
              contractWarning = `Token mint (${post.mint}) is NOT the official Solana USDT mint (${network.usdtAddress}). Possible Flash/Fake USDT!`;
            }

            amount = Math.abs(diff).toString();

            if (diff > 0) {
              to = post.owner || "";
            } else {
              from = post.owner || "";
            }

            if (trimmedWallet && post.owner === trimmedWallet) {
              break;
            }
          }
        }
      }

      if (trimmedWallet) {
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
        blockNumber: tx.slot,
        fee,
        walletNativeBalance,
        walletUsdtBalance,
        isContractWhitelisted,
        contractAddress,
        contractWarning,
      };

    } catch (error: any) {
      console.error(`Solana Verification Error with RPC ${rpcUrl}:`, error);
      lastError = error;
    }
  }

  throw new Error(lastError?.message || "Failed to fetch transaction details from Solana RPCs");
}
