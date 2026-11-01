import { VerificationResult } from "@/lib/web3/verifier";
import { networks } from "@/lib/web3/networks";
import { CheckCircle2, XCircle, AlertTriangle, ArrowRightLeft, ArrowDownToLine, ArrowUpFromLine, ExternalLink, ShieldCheck, ShieldAlert, Copy, Check } from "lucide-react";
import { CryptoLogo } from "./CryptoLogo";
import Image from "next/image";
import { useState } from "react";

interface Props {
  result: VerificationResult;
  networkId: string;
}

export default function TransactionResult({ result, networkId }: Props) {
  const [copiedKey, setCopiedKey] = useState<string | null>(null);
  const network = networks.find((n) => n.id === networkId);
  const explorerUrl = network?.explorerUrl || "";

  const copyToClipboard = (text: string, key: string) => {
    navigator.clipboard.writeText(text);
    setCopiedKey(key);
    setTimeout(() => setCopiedKey(null), 2000);
  };

  const renderBadge = () => {
    switch (result.status) {
      case "VALID":
        if (result.type === "RECEIVED" || result.type === "SENT") {
          return (
            <div className="flex items-center gap-2 bg-emerald-500/15 text-emerald-400 px-4 py-2 rounded-full border border-emerald-500/30 text-xs font-bold tracking-wide shadow-[0_0_20px_rgba(16,185,129,0.25)]">
              <CheckCircle2 size={16} />
              <span>VALID & MATCHED</span>
            </div>
          );
        }
        return (
          <div className="flex items-center gap-2 bg-cyan-500/15 text-cyan-400 px-4 py-2 rounded-full border border-cyan-500/30 text-xs font-bold tracking-wide shadow-[0_0_20px_rgba(6,182,212,0.25)]">
            <CheckCircle2 size={16} />
            <span>CONFIRMED ON CHAIN</span>
          </div>
        );
      case "INVALID":
        return (
          <div className="flex items-center gap-2 bg-red-500/15 text-red-400 px-4 py-2 rounded-full border border-red-500/30 text-xs font-bold tracking-wide shadow-[0_0_20px_rgba(239,68,68,0.25)]">
            <XCircle size={16} />
            <span>INVALID / MISMATCH</span>
          </div>
        );
      case "FAILED":
        return (
          <div className="flex items-center gap-2 bg-amber-500/15 text-amber-400 px-4 py-2 rounded-full border border-amber-500/30 text-xs font-bold tracking-wide shadow-[0_0_20px_rgba(245,158,11,0.25)]">
            <AlertTriangle size={16} />
            <span>FAILED ON CHAIN</span>
          </div>
        );
      case "NOT_FOUND":
      default:
        return (
          <div className="flex items-center gap-2 bg-white/[0.06] text-foreground/80 px-4 py-2 rounded-full border border-white/[0.12] text-xs font-bold tracking-wide">
            <XCircle size={16} />
            <span>TRANSACTION NOT FOUND</span>
          </div>
        );
    }
  };

  const renderTypeIcon = () => {
    switch (result.type) {
      case "RECEIVED": return <ArrowDownToLine className="text-emerald-400" size={20} />;
      case "SENT": return <ArrowUpFromLine className="text-red-400" size={20} />;
      default: return <ArrowRightLeft className="text-cyan-400" size={20} />;
    }
  };

  const typeColor = result.type === "RECEIVED" ? "text-emerald-400" : result.type === "SENT" ? "text-red-400" : "text-cyan-400";

  return (
    <div className="glass-panel rounded-3xl p-6 sm:p-7 shadow-2xl relative overflow-hidden space-y-6 border border-white/[0.09] animate-in fade-in slide-in-from-bottom-4 duration-500">
      
      {/* Dossier Header */}
      <div className="flex flex-wrap justify-between items-center gap-3 pb-4 border-b border-white/[0.08]">
        <div className="flex items-center gap-2.5">
          <div className="w-8 h-8 rounded-xl bg-amber-500/10 border border-amber-500/30 flex items-center justify-center">
            <Image src="/Logo2.png" alt="777" width={22} height={22} className="object-contain" />
          </div>
          <div>
            <h3 className="text-base font-extrabold text-foreground font-heading">On-Chain Audit Dossier</h3>
            <p className="text-[11px] text-foreground/50 font-mono uppercase">{network?.name || "Detected Network"}</p>
          </div>
        </div>
        {renderBadge()}
      </div>

      {result.error && (
        <div className="p-4 bg-red-500/15 border border-red-500/30 rounded-2xl text-red-400 text-xs flex items-start gap-3">
          <AlertTriangle size={18} className="shrink-0 mt-0.5" />
          <p className="leading-relaxed">{result.error}</p>
        </div>
      )}

      {/* Official Whitelist vs Counterfeit Flash Alert */}
      {result.contractWarning ? (
        <div className="p-5 bg-red-500/15 border-2 border-red-500/50 rounded-2xl text-red-400 text-xs flex items-start gap-3.5 shadow-[0_0_25px_rgba(239,68,68,0.25)]">
          <ShieldAlert size={26} className="shrink-0 mt-0.5 text-red-400 animate-pulse" />
          <div className="flex-1 space-y-2">
            <div className="font-extrabold text-sm tracking-wide text-red-400 uppercase flex items-center gap-1.5">
              <span>CRITICAL FRAUD ALERT: COUNTERFEIT / FLASH TOKEN DETECTED</span>
            </div>
            <p className="text-foreground/90 text-xs leading-relaxed">{result.contractWarning}</p>
            {result.contractAddress && result.contractAddress !== "NATIVE" && (
              <div className="text-[11px] bg-[#070a12] p-3 rounded-xl border border-red-500/30 font-mono break-all text-red-300">
                <span className="font-bold text-foreground/60">Fake/Unauthorized Token Address:</span> {result.contractAddress}
              </div>
            )}
          </div>
        </div>
      ) : result.isContractWhitelisted && result.contractAddress && result.contractAddress !== "NATIVE" ? (
        <div className="p-4 sm:p-5 bg-emerald-500/10 border border-emerald-500/30 rounded-2xl text-emerald-400 text-xs flex items-start gap-3.5 shadow-[0_0_25px_rgba(16,185,129,0.15)]">
          <div className="w-10 h-10 rounded-xl bg-emerald-500/20 border border-emerald-500/40 flex items-center justify-center shrink-0 p-1">
            <CryptoLogo symbol="USDT" size={28} />
          </div>
          <div className="flex-1 space-y-2">
            <div className="flex items-center gap-2 font-extrabold text-sm text-emerald-400">
              <ShieldCheck size={18} className="text-emerald-400" />
              <span>OFFICIAL TETHER SMART CONTRACT VERIFIED</span>
            </div>
            <p className="text-foreground/80 text-[11px] leading-relaxed">
              Token transfer occurred through Tether&apos;s genuine, official smart contract on {network?.name}. Authenticity is 100% cryptographically guaranteed.
            </p>
            <div className="flex items-center justify-between flex-wrap gap-2 text-[11px] bg-[#070a12] p-2.5 rounded-xl border border-emerald-500/20 font-mono">
              <span className="text-foreground/70 break-all">
                <strong className="text-emerald-400">Whitelisted Contract:</strong> {result.contractAddress}
              </span>
              <a
                href={`${explorerUrl}/address/${result.contractAddress}`}
                target="_blank"
                rel="noreferrer"
                className="inline-flex items-center gap-1 text-cyan-400 hover:underline ml-auto"
              >
                <span>View on Explorer</span>
                <ExternalLink size={12} />
              </a>
            </div>
          </div>
        </div>
      ) : result.contractAddress === "NATIVE" ? (
        <div className="p-3.5 bg-cyan-500/10 border border-cyan-500/25 rounded-2xl text-cyan-400 text-xs flex items-center gap-2.5">
          <ShieldCheck size={18} className="shrink-0 text-cyan-400" />
          <span>Protocol-Level Native Transfer ({network?.nativeCurrency.symbol}) — Verified On-Chain</span>
        </div>
      ) : null}

      {/* Target Wallet Live Balances if provided */}
      {(result.walletNativeBalance !== undefined || result.walletUsdtBalance !== undefined) && (
        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
          <div className="bg-[#070a12]/70 p-4 rounded-2xl border border-white/[0.08] flex items-center gap-3">
            <CryptoLogo symbol={network?.nativeCurrency.symbol || ""} size={28} />
            <div className="min-w-0 flex-1">
              <p className="text-[10px] text-foreground/50 font-bold uppercase tracking-wider">Your {network?.nativeCurrency.symbol} Balance</p>
              <p className="text-lg font-extrabold text-foreground font-mono truncate">
                {result.walletNativeBalance || "0"} <span className="text-xs text-foreground/60">{network?.nativeCurrency.symbol}</span>
              </p>
            </div>
          </div>
          <div className="bg-[#070a12]/70 p-4 rounded-2xl border border-emerald-500/20 flex items-center gap-3">
            <CryptoLogo symbol="USDT" size={28} />
            <div className="min-w-0 flex-1">
              <p className="text-[10px] text-emerald-400/80 font-bold uppercase tracking-wider">Your USDT Balance</p>
              <p className="text-lg font-extrabold text-emerald-400 font-mono truncate">
                ${result.walletUsdtBalance || "0"} <span className="text-xs text-emerald-400/80">USDT</span>
              </p>
            </div>
          </div>
        </div>
      )}

      {/* Detailed Transfer Dossier Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 gap-3.5">
        
        {/* Amount Transferred Card */}
        <div className="bg-[#070a12]/80 p-4 rounded-2xl border border-white/[0.08] flex items-center gap-3.5">
          <CryptoLogo symbol={result.symbol} size={40} />
          <div>
            <p className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider">Settled Amount</p>
            <p className="text-2xl font-extrabold text-foreground font-mono flex items-center gap-2">
              <span>{result.amount}</span>
              <span className="text-base text-gold-gradient font-bold">{result.symbol}</span>
            </p>
          </div>
        </div>

        {/* Transfer Action Type */}
        <div className="bg-[#070a12]/80 p-4 rounded-2xl border border-white/[0.08] flex items-center gap-3.5">
          <div className={`p-2.5 rounded-xl bg-white/[0.04] border border-white/[0.1] ${typeColor}`}>
            {renderTypeIcon()}
          </div>
          <div>
            <p className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider">Payment Direction</p>
            <p className={`text-base font-bold ${typeColor}`}>
              {result.type === "RECEIVED" ? "Inbound Credit (Received)" : result.type === "SENT" ? "Outbound Transfer (Sent)" : "General Smart Contract Call"}
            </p>
          </div>
        </div>

        {/* Sender & Recipient Dossier */}
        <div className="bg-[#070a12]/80 p-4 rounded-2xl border border-white/[0.08] col-span-1 md:col-span-2 space-y-3">
          {/* From */}
          <div>
            <div className="flex items-center justify-between mb-1">
              <span className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider">Sender (From Address)</span>
              {result.from && (
                <button
                  type="button"
                  onClick={() => copyToClipboard(result.from, "from")}
                  className="text-[10px] text-cyan-400 hover:text-cyan-300 flex items-center gap-1 font-mono"
                >
                  {copiedKey === "from" ? <Check size={11} /> : <Copy size={11} />}
                  <span>{copiedKey === "from" ? "Copied" : "Copy"}</span>
                </button>
              )}
            </div>
            {result.from ? (
              <a href={`${explorerUrl}/address/${result.from}`} target="_blank" rel="noreferrer" className="flex items-center gap-1.5 text-cyan-400 hover:underline font-mono text-xs break-all">
                <span>{result.from}</span>
                <ExternalLink size={12} className="shrink-0" />
              </a>
            ) : (
              <span className="text-xs text-foreground/40 font-mono">N/A</span>
            )}
          </div>

          <div className="border-t border-white/[0.05]" />

          {/* To */}
          <div>
            <div className="flex items-center justify-between mb-1">
              <span className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider">Recipient (To Address)</span>
              {result.to && (
                <button
                  type="button"
                  onClick={() => copyToClipboard(result.to, "to")}
                  className="text-[10px] text-cyan-400 hover:text-cyan-300 flex items-center gap-1 font-mono"
                >
                  {copiedKey === "to" ? <Check size={11} /> : <Copy size={11} />}
                  <span>{copiedKey === "to" ? "Copied" : "Copy"}</span>
                </button>
              )}
            </div>
            {result.to ? (
              <a href={`${explorerUrl}/address/${result.to}`} target="_blank" rel="noreferrer" className="flex items-center gap-1.5 text-emerald-400 hover:underline font-mono text-xs break-all">
                <span>{result.to}</span>
                <ExternalLink size={12} className="shrink-0" />
              </a>
            ) : (
              <span className="text-xs text-foreground/40 font-mono">N/A</span>
            )}
          </div>
        </div>

        {/* Block Height */}
        <div className="bg-[#070a12]/80 p-4 rounded-2xl border border-white/[0.08]">
          <p className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider mb-1">Block Height</p>
          <p className="font-mono text-sm font-bold text-foreground">#{result.blockNumber || "N/A"}</p>
        </div>
        
        {/* Network Gas Fee */}
        <div className="bg-[#070a12]/80 p-4 rounded-2xl border border-white/[0.08]">
          <p className="text-[10px] text-foreground/50 uppercase font-bold tracking-wider mb-1">Network Gas Fee</p>
          <p className="font-mono text-sm font-bold text-foreground">{result.fee} {network?.nativeCurrency.symbol}</p>
        </div>
      </div>
    </div>
  );
}
