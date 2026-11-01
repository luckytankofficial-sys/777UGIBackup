"use client";

import { useState } from "react";
import TransactionForm from "@/components/TransactionForm";
import TransactionResult from "@/components/TransactionResult";
import BalanceResultDisplay from "@/components/BalanceResult";
import { verifyTransaction, VerificationResult } from "@/lib/web3/verifier";
import { getWalletBalances, BalanceResult } from "@/lib/web3/balance";
import { CryptoLogo } from "@/components/CryptoLogo";
import { ShieldAlert, ShieldCheck, Zap, Layers } from "lucide-react";

export default function Home() {
  const [txResult, setTxResult] = useState<VerificationResult | null>(null);
  const [networkId, setNetworkId] = useState<string>("");
  
  const [balanceResults, setBalanceResults] = useState<BalanceResult[]>([]);
  const [checkedAddress, setCheckedAddress] = useState<string>("");

  const [isLoading, setIsLoading] = useState(false);

  const handleVerify = async (checks: { networkId: string, walletAddress: string }[], txHash: string) => {
    setIsLoading(true);
    setTxResult(null);
    setBalanceResults([]);
    setNetworkId("");
    
    let lastError: any = null;
    let foundResult: VerificationResult | null = null;
    let successfulNetworkId = "";

    for (const check of checks) {
      try {
        const verificationResult = await verifyTransaction(check.networkId, check.walletAddress, txHash);
        if (verificationResult.status !== "NOT_FOUND") {
          foundResult = verificationResult;
          successfulNetworkId = check.networkId;
          break;
        }
      } catch (error: any) {
        lastError = error;
      }
    }

    if (foundResult) {
      setTxResult(foundResult);
      setNetworkId(successfulNetworkId);
    } else {
      setTxResult({
        status: "NOT_FOUND",
        type: "UNRELATED",
        amount: "0",
        symbol: "",
        from: "",
        to: "",
        blockNumber: 0,
        fee: "0",
        error: lastError?.message || "Transaction not found on the detected networks.",
      });
      setNetworkId(checks[0]?.networkId || "");
    }
    
    setIsLoading(false);
  };

  const handleCheckBalance = async (networkIds: string[], walletAddress: string) => {
    setIsLoading(true);
    setTxResult(null);
    setBalanceResults([]);
    setCheckedAddress(walletAddress);

    const promises = networkIds.map(id => getWalletBalances(id, walletAddress));
    const results = await Promise.all(promises);
    
    setBalanceResults(results);
    setIsLoading(false);
  };

  const hasResult = txResult || balanceResults.length > 0;

  return (
    <div className="flex-1 w-full flex flex-col items-center justify-start py-8 md:py-12 px-4 sm:px-6 lg:px-8">
      <div className="w-full max-w-5xl space-y-8">
        
        {/* 777 Luxury Hero Section */}
        <div className="text-center space-y-3.5">
          <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-amber-500/10 border border-amber-500/30 text-amber-400 text-xs font-bold tracking-wide uppercase shadow-[0_0_20px_rgba(245,158,11,0.15)]">
            <Zap size={14} className="text-amber-400 animate-pulse" />
            <span>777 Decentralized On-Chain Auditor • Anti-Flash ID Shield</span>
          </div>

          <h2 className="text-3xl sm:text-4xl md:text-5xl font-extrabold tracking-tight text-foreground font-heading leading-tight">
            Verify Crypto Transactions with <span className="text-gold-gradient">Absolute Precision</span>
          </h2>

          <p className="max-w-2xl mx-auto text-sm sm:text-base text-foreground/65 leading-relaxed">
            Real-time on-chain verification across TRON, Ethereum, BSC & Solana. Automatically detects counterfeit token contracts and protects against Flash USDT scams.
          </p>
        </div>

        {/* Active Protocols & Official Contract Whitelist Bar */}
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 w-full">
          {/* TRON */}
          <div className="glass-panel p-3.5 rounded-2xl flex items-center gap-3 transition-all hover:border-red-500/40 hover:shadow-[0_0_20px_rgba(239,0,39,0.15)]">
            <CryptoLogo symbol="TRX" size={32} />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-1.5">
                <span className="text-xs font-bold text-foreground truncate">TRON</span>
                <span className="text-[10px] font-semibold text-red-400 bg-red-500/10 px-1.5 py-0.2 rounded">TRC20</span>
              </div>
              <p className="text-[10px] font-mono text-foreground/50 truncate">TR7NHqje...Lj6t</p>
            </div>
          </div>

          {/* BNB Smart Chain */}
          <div className="glass-panel p-3.5 rounded-2xl flex items-center gap-3 transition-all hover:border-amber-500/40 hover:shadow-[0_0_20px_rgba(243,186,47,0.15)]">
            <CryptoLogo symbol="BNB" size={32} />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-1.5">
                <span className="text-xs font-bold text-foreground truncate">BNB Chain</span>
                <span className="text-[10px] font-semibold text-amber-400 bg-amber-500/10 px-1.5 py-0.2 rounded">BEP20</span>
              </div>
              <p className="text-[10px] font-mono text-foreground/50 truncate">0x55d398...7955</p>
            </div>
          </div>

          {/* Ethereum */}
          <div className="glass-panel p-3.5 rounded-2xl flex items-center gap-3 transition-all hover:border-indigo-500/40 hover:shadow-[0_0_20px_rgba(98,126,234,0.15)]">
            <CryptoLogo symbol="ETH" size={32} />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-1.5">
                <span className="text-xs font-bold text-foreground truncate">Ethereum</span>
                <span className="text-[10px] font-semibold text-indigo-400 bg-indigo-500/10 px-1.5 py-0.2 rounded">ERC20</span>
              </div>
              <p className="text-[10px] font-mono text-foreground/50 truncate">0xdac17f...1ec7</p>
            </div>
          </div>

          {/* Solana */}
          <div className="glass-panel p-3.5 rounded-2xl flex items-center gap-3 transition-all hover:border-cyan-500/40 hover:shadow-[0_0_20px_rgba(20,241,149,0.15)]">
            <CryptoLogo symbol="SOL" size={32} />
            <div className="min-w-0 flex-1">
              <div className="flex items-center gap-1.5">
                <span className="text-xs font-bold text-foreground truncate">Solana</span>
                <span className="text-[10px] font-semibold text-cyan-400 bg-cyan-500/10 px-1.5 py-0.2 rounded">SPL</span>
              </div>
              <p className="text-[10px] font-mono text-foreground/50 truncate">Es9vMFrz...wNYB</p>
            </div>
          </div>
        </div>

        {/* Main Content Grid */}
        <div className="grid grid-cols-1 lg:grid-cols-12 gap-8 items-start w-full">
          <div className={`${hasResult ? 'lg:col-span-5' : 'lg:col-span-8 lg:col-start-3'} w-full transition-all duration-500`}>
            <TransactionForm 
              onVerify={handleVerify} 
              onCheckBalance={handleCheckBalance}
              isLoading={isLoading} 
            />
          </div>
          
          {hasResult && (
            <div className="lg:col-span-7 w-full h-full animate-in fade-in zoom-in-95 duration-500">
              {txResult && (
                <TransactionResult result={txResult} networkId={networkId} />
              )}
              {balanceResults.length > 0 && (
                <BalanceResultDisplay results={balanceResults} walletAddress={checkedAddress} />
              )}
            </div>
          )}
        </div>
        
      </div>
    </div>
  );
}
