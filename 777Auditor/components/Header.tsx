import LogoutButton from "./LogoutButton";
import { cookies } from "next/headers";
import Image from "next/image";
import { ThemeToggle } from "./ThemeToggle";
import { ShieldCheck } from "lucide-react";

export default async function Header() {
  const cookieStore = await cookies();
  const isAuthenticated = cookieStore.has("auth_token");

  return (
    <header className="border-b border-white/[0.08] bg-[#070a12]/80 backdrop-blur-xl sticky top-0 z-50">
      <div className="container mx-auto px-4 py-3.5 flex items-center justify-between">
        
        {/* Brand Logo & Name */}
        <div className="flex items-center gap-3.5">
          <div className="relative flex items-center justify-center w-11 h-11 rounded-xl bg-[#0f172a] border border-amber-500/30 shadow-[0_0_15px_rgba(245,158,11,0.25)] p-1.5 overflow-hidden group">
            <Image 
              src="/Logo1.png" 
              alt="777 Crypto Auditor Logo" 
              width={40} 
              height={40} 
              className="object-contain w-full h-full transform transition-transform group-hover:scale-105"
              priority
            />
          </div>
          <div>
            <div className="flex items-center gap-2">
              <span className="text-xl font-extrabold tracking-tight text-gold-gradient font-heading">777</span>
              <span className="text-sm font-bold tracking-wider text-foreground/95 uppercase">Crypto Auditor</span>
            </div>
            <div className="flex items-center gap-1.5 mt-0.5">
              <span className="relative flex h-2 w-2">
                <span className="animate-ping absolute inline-flex h-full w-full rounded-full bg-emerald-400 opacity-75"></span>
                <span className="relative inline-flex rounded-full h-2 w-2 bg-emerald-500"></span>
              </span>
              <span className="text-[10px] font-semibold tracking-wider uppercase text-emerald-400">Anti-Fraud Engine Active</span>
            </div>
          </div>
        </div>

        {/* Right Action Bar */}
        <nav className="flex items-center gap-3 text-sm font-medium">
          <div className="hidden md:flex items-center gap-1.5 px-3 py-1 rounded-full bg-white/[0.04] border border-white/[0.08] text-xs text-foreground/70">
            <ShieldCheck size={14} className="text-cyan-400" />
            <span>Multi-Chain Whitelist Protection</span>
          </div>
          <ThemeToggle />
          {isAuthenticated && <LogoutButton />}
        </nav>
      </div>
    </header>
  );
}
