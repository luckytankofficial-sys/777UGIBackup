"use server";

import { ethers } from "ethers";
import { Connection, PublicKey } from "@solana/web3.js";
import { TronWeb } from "tronweb";
import { networks } from "./networks";

export interface BalanceResult {
  networkId: string;
  nativeBalance: string;
  usdtBalance: string;
  error?: string;
}

const ERC20_ABI = [
  "function balanceOf(address owner) view returns (uint256)"
];

export async function getWalletBalances(networkId: string, walletAddress: string): Promise<BalanceResult> {
  const network = networks.find(n => n.id === networkId);
  if (!network) {
    return { networkId, nativeBalance: "0", usdtBalance: "0", error: "Invalid network" };
  }

  const cleanAddress = walletAddress.trim();
  const rpcUrls = [network.rpcUrl, ...(network.fallbackRpcUrls || [])];

  for (const rpcUrl of rpcUrls) {
    try {
      if (network.family === "EVM") {
        if (!ethers.isAddress(cleanAddress)) {
          return { networkId, nativeBalance: "0", usdtBalance: "0", error: "Invalid EVM address" };
        }

        const provider = new ethers.JsonRpcProvider(rpcUrl);
        const nativeBalancePromise = provider.getBalance(cleanAddress).catch(() => BigInt(0));
        const usdtContract = new ethers.Contract(network.usdtAddress, ERC20_ABI, provider);
        const usdtBalancePromise = usdtContract.balanceOf(cleanAddress).catch(() => BigInt(0));

        const [nativeBal, usdtBal] = await Promise.all([nativeBalancePromise, usdtBalancePromise]);
        const usdtDecimals = network.id === "ethereum" ? 6 : 18;

        return {
          networkId,
          nativeBalance: ethers.formatEther(nativeBal),
          usdtBalance: ethers.formatUnits(usdtBal, usdtDecimals)
        };
      } 
      
      else if (network.family === "SOLANA") {
        let pubKey: PublicKey;
        try {
          pubKey = new PublicKey(cleanAddress);
        } catch (e) {
          return { networkId, nativeBalance: "0", usdtBalance: "0", error: "Invalid Solana address" };
        }

        const connection = new Connection(rpcUrl, { commitment: "confirmed" });
        const nativeBalPromise = connection.getBalance(pubKey).catch(() => 0);
        const usdtMint = new PublicKey(network.usdtAddress);
        const usdtTokenAccountsPromise = connection.getParsedTokenAccountsByOwner(pubKey, {
          mint: usdtMint
        }).catch(() => ({ value: [] }));

        const [nativeBal, tokenAccounts] = await Promise.all([nativeBalPromise, usdtTokenAccountsPromise]);

        let usdtBal = "0";
        if (tokenAccounts && tokenAccounts.value.length > 0) {
          usdtBal = tokenAccounts.value[0].account.data.parsed.info.tokenAmount.uiAmountString;
        }

        return {
          networkId,
          nativeBalance: (nativeBal / 1e9).toString(),
          usdtBalance: usdtBal
        };
      }
      
      else if (network.family === "TRON") {
        const tronWeb = new TronWeb({
          fullHost: rpcUrl,
        });

        if (!tronWeb.isAddress(cleanAddress)) {
          return { networkId, nativeBalance: "0", usdtBalance: "0", error: "Invalid Tron address" };
        }

        const nativeBalPromise = tronWeb.trx.getBalance(cleanAddress).catch(() => 0);
        
        let usdtBalStr = "0";
        try {
          tronWeb.setAddress(cleanAddress);
          const contract = await tronWeb.contract().at(network.usdtAddress);
          const usdtBal = await contract.balanceOf(cleanAddress).call();
          usdtBalStr = (Number(BigInt(usdtBal.toString())) / 1e6).toString();
        } catch (e) {
          console.warn("Failed to fetch TRON USDT balance:", e);
        }

        const nativeBal = await nativeBalPromise;

        return {
          networkId,
          nativeBalance: (nativeBal / 1e6).toString(),
          usdtBalance: usdtBalStr
        };
      }
    } catch (error: any) {
      console.warn(`Balance query failed on ${rpcUrl}, trying fallback...`, error.message);
      // Try next RPC
    }
  }

  return { networkId, nativeBalance: "0", usdtBalance: "0", error: "Failed to connect to blockchain RPCs" };
}
