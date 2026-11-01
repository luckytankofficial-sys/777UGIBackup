import React from "react";

interface CryptoLogoProps {
  symbol: string;
  size?: number;
  className?: string;
}

export function CryptoLogo({ symbol, size = 24, className = "" }: CryptoLogoProps) {
  const s = symbol.toUpperCase();

  const getLogoUrl = () => {
    switch (s) {
      case "ETH":
      case "ETHEREUM":
        return "/logos/eth.png";
      case "BNB":
      case "BSC":
        return "/logos/bnb.png";
      case "SOL":
      case "SOLANA":
        return "/logos/sol.png";
      case "TRX":
      case "TRON":
        return "/logos/trx.png";
      case "USDT":
        return "/logos/usdt_3d.png";
      case "777":
        return "/logos/777logo.png";
      default:
        return null;
    }
  };

  const url = getLogoUrl();

  if (url) {
    return (
      <div 
        className={`inline-flex items-center justify-center shrink-0 rounded-full overflow-hidden shadow-sm ${className}`}
        style={{ width: size, height: size }}
      >
        <img 
          src={url} 
          alt={`${symbol} logo`} 
          width={size} 
          height={size} 
          className="w-full h-full object-contain"
        />
      </div>
    );
  }

  // Generic coin icon fallback
  return (
    <svg width={size} height={size} viewBox="0 0 32 32" xmlns="http://www.w3.org/2000/svg" className={className}>
      <circle cx="16" cy="16" r="16" fill="#888888" />
      <circle cx="16" cy="16" r="11" fill="none" stroke="white" strokeWidth="2" />
      <text x="16" y="20" fontSize="12" fill="white" textAnchor="middle" fontWeight="bold">?</text>
    </svg>
  );
}
