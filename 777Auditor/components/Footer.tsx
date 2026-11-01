export default function Footer() {
  return (
    <footer className="border-t border-white/[0.08] bg-[#070a12]/90 py-6 mt-auto">
      <div className="container mx-auto px-4 flex flex-col sm:flex-row items-center justify-between gap-4 text-xs text-foreground/50">
        <div className="flex items-center gap-2">
          <span className="font-bold text-gold-gradient font-heading">777</span>
          <span>© 2026 Triple Seven Security Network. All rights reserved.</span>
        </div>
        <div className="flex items-center gap-4 text-foreground/40 font-mono text-[11px]">
          <span>TRON • BSC • ETH • SOLANA</span>
          <span>•</span>
          <span className="text-emerald-400/80">Anti-Flash ID Protected</span>
        </div>
      </div>
    </footer>
  );
}
