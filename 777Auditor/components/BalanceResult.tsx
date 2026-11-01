import { BalanceResult } from "@/lib/web3/balance";
import { networks } from "@/lib/web3/networks";
import { Wallet, AlertCircle, ExternalLink } from "lucide-react";
import { CryptoLogo } from "./CryptoLogo";
import Image from "next/image";

interface Props {
  results: BalanceResult[];
  walletAddress: string;
}

export default function BalanceResultDisplay({ results, walletAddress }: Props) {
  return (
    <div className="glass-panel rounded-3xl p-6 sm:p-7 shadow-2xl relative overflow-hidden space-y-6 border border-white/[0.09] animate-in fade-in slide-in-from-bottom-4 duration-500">
      
      {/* Dossier Header */}
      <div className="flex flex-wrap justify-between items-center gap-3 pb-4 border-b border-white/[0.08]">
        <div className="flex items-center gap-3">
          <div className="w-10 h-10 rounded-2xl bg-cyan-500/15 border border-cyan-500/30 flex items-center justify-center text-cyan-400">
            <Wallet size={20} />
          </div>
          <div>
            <h3 className="text-base font-extrabold text-foreground font-heading">Multi-Chain Vault Audit</h3>
            <p className="text-[11px] font-mono text-cyan-400 break-all">{walletAddress}</p>
          </div>
        </div>
        <div className="px-3 py-1 rounded-full bg-white/[0.05] border border-white/[0.1] text-[11px] font-mono text-foreground/60">
          {results.length} Chains Queried
        </div>
      </div>

      <div className="space-y-3.5">
        {results.map((result, idx) => {
          const network = networks.find(n => n.id === result.networkId);
          if (!network) return null;

          if (result.error) {
            return (
              <div key={idx} className="p-4 rounded-2xl border border-red-500/30 bg-red-500/10 flex items-start gap-3">
                <AlertCircle size={18} className="text-red-400 shrink-0 mt-0.5" />
                <div>
                  <div className="flex items-center gap-2 text-red-400 font-bold text-xs mb-1">
                    <CryptoLogo symbol={network.nativeCurrency.symbol} size={16} />
                    <span>{network.name}</span>
                  </div>
                  <p className="text-xs text-red-300/80">{result.error}</p>
                </div>
              </div>
            );
          }

          return (
            <div key={idx} className="p-4 rounded-2xl border border-white/[0.08] bg-[#070a12]/80 hover:border-white/[0.15] transition-all space-y-3">
              <div className="flex items-center justify-between">
                <h4 className="font-bold text-sm text-foreground flex items-center gap-2.5">
                  <CryptoLogo symbol={network.nativeCurrency.symbol} size={22} />
                  <span>{network.name}</span>
                </h4>
                <a
                  href={`${network.explorerUrl}/address/${walletAddress}`}
                  target="_blank"
                  rel="noreferrer"
                  className="text-[11px] text-cyan-400 hover:text-cyan-300 flex items-center gap-1 font-mono hover:underline"
                >
                  <span>Explorer</span>
                  <ExternalLink size={11} />
                </a>
              </div>
              
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                {/* Native Currency */}
                <div className="bg-[#0f172a]/60 p-3.5 rounded-xl border border-white/[0.06] flex items-center gap-3">
                  <CryptoLogo symbol={network.nativeCurrency.symbol} size={24} />
                  <div className="min-w-0 flex-1">
                    <p className="text-[10px] text-foreground/50 font-bold uppercase tracking-wider">{network.nativeCurrency.symbol} Native</p>
                    <p className="text-base font-extrabold font-mono text-foreground truncate" title={result.nativeBalance}>
                      {Number(result.nativeBalance).toLocaleString(undefined, { maximumFractionDigits: 6 })}
                    </p>
                  </div>
                </div>
                
                {/* USDT Tether */}
                <div className="bg-[#0f172a]/60 p-3.5 rounded-xl border border-emerald-500/20 flex items-center gap-3">
                  <CryptoLogo symbol="USDT" size={24} />
                  <div className="min-w-0 flex-1">
                    <p className="text-[10px] text-emerald-400/80 font-bold uppercase tracking-wider">USDT Tether Balance</p>
                    <p className="text-base font-extrabold font-mono text-emerald-400 truncate" title={result.usdtBalance}>
                      ${Number(result.usdtBalance).toLocaleString(undefined, { maximumFractionDigits: 4 })}
                    </p>
                  </div>
                </div>
              </div>
            </div>
          );
        })}

        {results.length === 0 && (
          <div className="p-8 text-center text-foreground/40 text-xs">
            No balances found on the queried networks.
          </div>
        )}
      </div>
    </div>
  );
}
