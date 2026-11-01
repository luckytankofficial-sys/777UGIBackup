"use client";

import { useState, useEffect } from "react";
import { Search, Loader2, Save, Settings, ChevronDown, ChevronUp, Wallet, ShieldCheck, Sparkles } from "lucide-react";
import { CryptoLogo } from "./CryptoLogo";

interface Props {
  onVerify: (checks: { networkId: string, walletAddress: string }[], txHash: string) => void;
  onCheckBalance: (networkIds: string[], walletAddress: string) => void;
  isLoading: boolean;
}

export default function TransactionForm({ onVerify, onCheckBalance, isLoading }: Props) {
  const [activeTab, setActiveTab] = useState<"transaction" | "balance">("transaction");
  const [txHash, setTxHash] = useState("");
  const [balanceAddress, setBalanceAddress] = useState("");
  const [error, setError] = useState("");
  const [showSettings, setShowSettings] = useState(false);

  // Global wallet addresses
  const [ethAddress, setEthAddress] = useState("");
  const [bscAddress, setBscAddress] = useState("");
  const [solAddress, setSolAddress] = useState("");
  const [trxAddress, setTrxAddress] = useState("");

  useEffect(() => {
    const currentUser = localStorage.getItem("currentUser") || "Admin777";
    
    const savedEth = localStorage.getItem(`ethAddress_${currentUser}`) || "";
    const savedBsc = localStorage.getItem(`bscAddress_${currentUser}`) || "";
    const savedSol = localStorage.getItem(`solAddress_${currentUser}`) || "";
    const savedTrx = localStorage.getItem(`trxAddress_${currentUser}`) || "";
    
    setEthAddress(savedEth);
    setBscAddress(savedBsc);
    setSolAddress(savedSol);
    setTrxAddress(savedTrx);
  }, []);

  const handleSaveSettings = () => {
    const currentUser = localStorage.getItem("currentUser") || "Admin777";
    localStorage.setItem(`ethAddress_${currentUser}`, ethAddress.trim());
    localStorage.setItem(`bscAddress_${currentUser}`, bscAddress.trim());
    localStorage.setItem(`solAddress_${currentUser}`, solAddress.trim());
    localStorage.setItem(`trxAddress_${currentUser}`, trxAddress.trim());
    setShowSettings(false);
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    setError("");

    if (activeTab === "balance") {
      const hash = balanceAddress.trim();
      if (!hash) {
        setError("Please enter a wallet address.");
        return;
      }
      
      if (hash.startsWith("0x") && hash.length === 42) {
        onCheckBalance(["ethereum", "bsc"], hash);
      } else if (hash.startsWith("T") && hash.length === 34) {
        onCheckBalance(["tron"], hash);
      } else if (hash.length >= 32 && hash.length <= 44 && !hash.startsWith("0x")) {
        onCheckBalance(["solana"], hash);
      } else {
        setError("Could not identify network from wallet address format.");
      }
      return;
    }

    const hash = txHash.trim();
    if (!hash) {
      setError("Please enter a transaction hash.");
      return;
    }

    const checks: { networkId: string, walletAddress: string }[] = [];

    // Auto-detect based on hash format
    if (hash.startsWith("0x") && hash.length === 66) {
      // EVM Hash - check ETH and BSC
      checks.push({ networkId: "ethereum", walletAddress: ethAddress.trim() });
      checks.push({ networkId: "bsc", walletAddress: bscAddress.trim() });
    } else if (hash.length === 64 && !hash.startsWith("0x")) {
      // Tron Hash
      checks.push({ networkId: "tron", walletAddress: trxAddress.trim() });
    } else if (hash.length >= 75 && hash.length <= 95) {
      // Solana Signature
      checks.push({ networkId: "solana", walletAddress: solAddress.trim() });
    } else {
      // Fallback heuristics
      if (hash.startsWith("0x")) {
        checks.push({ networkId: "ethereum", walletAddress: ethAddress.trim() });
        checks.push({ networkId: "bsc", walletAddress: bscAddress.trim() });
      }
      if (hash.length === 64) {
        checks.push({ networkId: "tron", walletAddress: trxAddress.trim() });
      }
      if (hash.length >= 70) {
        checks.push({ networkId: "solana", walletAddress: solAddress.trim() });
      }
      
      if (checks.length === 0) {
        setError("Invalid transaction hash format. Expected EVM (0x + 64 hex), Tron (64 hex), or Solana signature.");
        return;
      }
    }

    onVerify(checks, hash);
  };

  return (
    <div className="glass-panel rounded-3xl p-6 sm:p-7 shadow-2xl relative overflow-hidden space-y-6 border border-white/[0.09]">
      {/* Decorative Corner Glow */}
      <div className="absolute top-0 right-0 w-32 h-32 bg-amber-500/10 rounded-full blur-2xl pointer-events-none" />
      <div className="absolute bottom-0 left-0 w-32 h-32 bg-cyan-500/10 rounded-full blur-2xl pointer-events-none" />

      {/* 777 Segmented Glass Tabs */}
      <div className="flex bg-[#070a12]/70 p-1.5 rounded-2xl border border-white/[0.06] relative">
        <button
          type="button"
          onClick={() => setActiveTab("transaction")}
          className={`flex-1 py-3 text-xs sm:text-sm font-bold rounded-xl transition-all duration-300 flex items-center justify-center gap-2 ${
            activeTab === "transaction" 
              ? "bg-gradient-to-r from-amber-500 to-amber-600 text-black shadow-[0_0_20px_rgba(245,158,11,0.35)]" 
              : "text-foreground/60 hover:text-foreground hover:bg-white/[0.04]"
          }`}
        >
          <Search size={16} />
          <span>Verify Transaction Hash</span>
        </button>
        <button
          type="button"
          onClick={() => setActiveTab("balance")}
          className={`flex-1 py-3 text-xs sm:text-sm font-bold rounded-xl transition-all duration-300 flex items-center justify-center gap-2 ${
            activeTab === "balance" 
              ? "bg-gradient-to-r from-cyan-500 to-blue-600 text-white shadow-[0_0_20px_rgba(6,182,212,0.35)]" 
              : "text-foreground/60 hover:text-foreground hover:bg-white/[0.04]"
          }`}
        >
          <Wallet size={16} />
          <span>Check Wallet Balances</span>
        </button>
      </div>

      {/* Main Input Form */}
      <form onSubmit={handleSubmit} className="space-y-5">
        <div>
          <div className="flex items-center justify-between mb-2">
            <label htmlFor="inputValue" className="text-xs font-bold uppercase tracking-wider text-foreground/80 flex items-center gap-1.5">
              <span>{activeTab === "transaction" ? "Transaction Hash / Signature" : "Target Wallet Address"}</span>
            </label>
            <span className="text-[11px] font-mono text-foreground/40">
              {activeTab === "transaction" ? "TRON • BSC • ETH • SOLANA" : "Auto-detected by format"}
            </span>
          </div>

          <div className="relative group">
            <div className="absolute inset-y-0 left-0 pl-4 flex items-center pointer-events-none text-foreground/40 group-focus-within:text-cyan-400 transition-colors">
              {activeTab === "transaction" ? <Search size={18} /> : <Wallet size={18} />}
            </div>
            <input
              id="inputValue"
              type="text"
              placeholder={activeTab === "transaction" ? "Paste transaction hash (e.g. 0x... or Tron 64-hex / Solana sig)" : "Paste target wallet address (0x..., T..., or Base58)"}
              value={activeTab === "transaction" ? txHash : balanceAddress}
              onChange={(e) => activeTab === "transaction" ? setTxHash(e.target.value) : setBalanceAddress(e.target.value)}
              className="w-full bg-[#070a12]/80 border border-white/[0.1] rounded-2xl pl-11 pr-4 py-4 text-foreground focus:outline-none focus:ring-2 focus:ring-cyan-500/50 focus:border-cyan-500/80 transition-all placeholder:text-foreground/30 font-mono text-xs sm:text-sm shadow-inner"
              disabled={isLoading}
              required
            />
          </div>
        </div>

        {error && (
          <div className="p-3.5 rounded-xl bg-red-500/10 border border-red-500/25 text-red-400 text-xs flex items-center gap-2 animate-in fade-in">
            <span className="font-bold">Error:</span> {error}
          </div>
        )}

        {/* 777 Luxury High-Energy Action Button */}
        <button
          type="submit"
          disabled={isLoading}
          className="w-full relative group overflow-hidden bg-gradient-to-r from-amber-500 via-amber-400 to-yellow-500 hover:from-amber-400 hover:to-yellow-400 text-black font-extrabold py-4 px-6 rounded-2xl transition-all duration-300 shadow-[0_0_25px_rgba(245,158,11,0.3)] hover:shadow-[0_0_35px_rgba(245,158,11,0.5)] hover:-translate-y-0.5 flex items-center justify-center gap-2 disabled:opacity-60 disabled:cursor-not-allowed disabled:hover:translate-y-0 text-base"
        >
          {isLoading ? (
            <>
              <Loader2 size={20} className="animate-spin text-black" />
              <span>Scanning Multi-Chain Nodes...</span>
            </>
          ) : (
            <>
              <Sparkles size={18} className="text-black" />
              <span>{activeTab === "transaction" ? "Verify Transaction On-Chain" : "Inspect Wallet Balances"}</span>
            </>
          )}
        </button>
      </form>

      {/* Global Wallet Settings Accordion */}
      <div className="border border-white/[0.08] rounded-2xl overflow-hidden bg-[#070a12]/50 transition-all">
        <button 
          type="button"
          onClick={() => setShowSettings(!showSettings)}
          className="w-full px-5 py-3.5 flex items-center justify-between text-xs font-bold text-foreground/80 hover:bg-white/[0.03] transition-colors"
        >
          <div className="flex items-center gap-2.5">
            <div className="w-6 h-6 rounded-lg bg-amber-500/10 border border-amber-500/30 flex items-center justify-center text-amber-400">
              <Settings size={13} />
            </div>
            <span>Default Destination Wallets (Auto-Match)</span>
          </div>
          <div className="flex items-center gap-2 text-foreground/50 text-[11px]">
            <span>{showSettings ? "Hide" : "Configure"}</span>
            {showSettings ? <ChevronUp size={16} /> : <ChevronDown size={16} />}
          </div>
        </button>
        
        {showSettings && (
          <div className="p-5 border-t border-white/[0.06] space-y-4 animate-in slide-in-from-top-2">
            <p className="text-[11px] text-foreground/60 leading-relaxed">
              Set your target receiving wallets once. When you verify any transaction hash, 777Auditor instantly checks if you were the sender or recipient.
            </p>
            
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
              <div className="space-y-1">
                <label className="flex items-center gap-2 text-xs font-semibold text-foreground/80">
                  <CryptoLogo symbol="ETH" size={18} />
                  <span>Ethereum Wallet</span>
                </label>
                <input
                  type="text"
                  placeholder="0x..."
                  value={ethAddress}
                  onChange={(e) => setEthAddress(e.target.value)}
                  className="w-full bg-[#070a12] border border-white/[0.1] rounded-xl px-3 py-2 text-xs focus:outline-none focus:ring-1 focus:ring-cyan-500 font-mono"
                />
              </div>

              <div className="space-y-1">
                <label className="flex items-center gap-2 text-xs font-semibold text-foreground/80">
                  <CryptoLogo symbol="BNB" size={18} />
                  <span>BSC (BEP20) Wallet</span>
                </label>
                <input
                  type="text"
                  placeholder="0x..."
                  value={bscAddress}
                  onChange={(e) => setBscAddress(e.target.value)}
                  className="w-full bg-[#070a12] border border-white/[0.1] rounded-xl px-3 py-2 text-xs focus:outline-none focus:ring-1 focus:ring-cyan-500 font-mono"
                />
              </div>

              <div className="space-y-1">
                <label className="flex items-center gap-2 text-xs font-semibold text-foreground/80">
                  <CryptoLogo symbol="TRX" size={18} />
                  <span>TRON Wallet</span>
                </label>
                <input
                  type="text"
                  placeholder="T..."
                  value={trxAddress}
                  onChange={(e) => setTrxAddress(e.target.value)}
                  className="w-full bg-[#070a12] border border-white/[0.1] rounded-xl px-3 py-2 text-xs focus:outline-none focus:ring-1 focus:ring-cyan-500 font-mono"
                />
              </div>

              <div className="space-y-1">
                <label className="flex items-center gap-2 text-xs font-semibold text-foreground/80">
                  <CryptoLogo symbol="SOL" size={18} />
                  <span>Solana Wallet</span>
                </label>
                <input
                  type="text"
                  placeholder="Base58..."
                  value={solAddress}
                  onChange={(e) => setSolAddress(e.target.value)}
                  className="w-full bg-[#070a12] border border-white/[0.1] rounded-xl px-3 py-2 text-xs focus:outline-none focus:ring-1 focus:ring-cyan-500 font-mono"
                />
              </div>
            </div>
            
            <button
              onClick={handleSaveSettings}
              className="mt-2 w-full bg-cyan-500/15 hover:bg-cyan-500/25 border border-cyan-500/40 text-cyan-400 font-bold py-2.5 rounded-xl transition-all flex items-center justify-center gap-2 text-xs"
            >
              <Save size={14} />
              <span>Save Receiving Addresses</span>
            </button>
          </div>
        )}
      </div>

    </div>
  );
}
