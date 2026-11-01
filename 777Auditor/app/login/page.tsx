"use client";

import { useState, useEffect } from "react";
import { loginAction } from "@/app/actions/auth";
import { useRouter } from "next/navigation";
import Image from "next/image";
import { Loader2, Eye, EyeOff, User, UserPlus, LogIn, ShieldCheck, Lock } from "lucide-react";

export default function LoginPage() {
  const [isRegistering, setIsRegistering] = useState(false);
  
  const [username, setUsername] = useState("");
  const [password, setPassword] = useState("");
  const [confirmPassword, setConfirmPassword] = useState("");

  const [error, setError] = useState("");
  const [successMsg, setSuccessMsg] = useState("");
  const [isLoading, setIsLoading] = useState(false);
  const [showPassword, setShowPassword] = useState(false);
  const router = useRouter();

  // Initialize Admin777 in local storage if not exists
  useEffect(() => {
    const usersStr = localStorage.getItem("chainscan_users");
    let users: Record<string, string> = {};
    if (usersStr) {
      try {
        users = JSON.parse(usersStr);
      } catch (e) {}
    }
    
    // Hardcode the default Admin777 account if it's completely empty
    if (Object.keys(users).length === 0) {
      users = {
        "Admin777": "777"
      };
      localStorage.setItem("chainscan_users", JSON.stringify(users));
    }
  }, []);

  const handleToggleMode = () => {
    setIsRegistering(!isRegistering);
    setError("");
    setSuccessMsg("");
    setUsername("");
    setPassword("");
    setConfirmPassword("");
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setIsLoading(true);
    setError("");
    setSuccessMsg("");

    const usersStr = localStorage.getItem("chainscan_users") || "{}";
    let users: Record<string, string> = {};
    try {
      users = JSON.parse(usersStr);
    } catch (e) {}

    if (isRegistering) {
      if (password !== confirmPassword) {
        setError("Passwords do not match");
        setIsLoading(false);
        return;
      }
      
      if (username.length < 3) {
        setError("Username must be at least 3 characters");
        setIsLoading(false);
        return;
      }

      if (users[username]) {
        setError("Username already exists");
        setIsLoading(false);
        return;
      }

      users[username] = password;
      localStorage.setItem("chainscan_users", JSON.stringify(users));

      setSuccessMsg("Account created successfully! You can now log in.");
      setIsRegistering(false);
      setPassword("");
      setConfirmPassword("");
      setIsLoading(false);

    } else {
      if (users[username] === password) {
        localStorage.setItem("currentUser", username);

        const result = await loginAction(true);
        if (result.success) {
          router.push("/");
        } else {
          setError(result.error || "Authentication failed on server");
          setIsLoading(false);
        }
      } else {
        setError("Invalid username or password");
        setIsLoading(false);
      }
    }
  };

  return (
    <div className="flex-1 w-full flex flex-col items-center justify-center p-4 my-8">
      <div className="w-full max-w-md glass-panel rounded-3xl p-8 sm:p-9 shadow-2xl animate-in zoom-in-95 duration-500 relative border border-white/[0.09] overflow-hidden">
        
        {/* Decorative Ambient Glows */}
        <div className="absolute top-0 right-0 w-36 h-36 bg-amber-500/10 rounded-full blur-2xl pointer-events-none" />
        <div className="absolute bottom-0 left-0 w-36 h-36 bg-cyan-500/10 rounded-full blur-2xl pointer-events-none" />

        {/* 777 Brand Protocol Badge */}
        <div className="absolute top-3.5 right-4 bg-amber-500/15 border border-amber-500/30 text-amber-400 text-[10px] font-extrabold uppercase px-3 py-1 rounded-full shadow-lg tracking-wider">
          777 Official Protocol
        </div>

        <div className="flex flex-col items-center text-center space-y-3.5 mb-8">
          <div className="relative flex items-center justify-center w-16 h-16 rounded-2xl bg-[#0f172a] border border-amber-500/40 shadow-[0_0_25px_rgba(245,158,11,0.25)] p-2">
            <Image 
              src="/Logo1.png" 
              alt="777 Crypto Auditor Logo" 
              width={64} 
              height={64} 
              className="object-contain"
              priority
            />
          </div>
          <div>
            <div className="flex items-center justify-center gap-2">
              <span className="text-2xl font-extrabold text-gold-gradient font-heading">777</span>
              <span className="text-xl font-bold tracking-tight text-foreground">Crypto Auditor</span>
            </div>
            <p className="text-xs text-foreground/60 mt-1">
              {isRegistering 
                ? "Create an operator account for on-chain auditing access."
                : "Sign in to access real-time multi-chain audit suite."}
            </p>
          </div>
        </div>

        <form onSubmit={handleSubmit} className="space-y-4">
          <div className="space-y-1.5">
            <label className="text-[11px] font-bold uppercase tracking-wider text-foreground/70">
              Username
            </label>
            <div className="relative">
              <div className="absolute left-3.5 top-1/2 -translate-y-1/2 text-foreground/40">
                <User size={18} />
              </div>
              <input
                id="username"
                type="text"
                placeholder="Enter username (Default: Admin777)"
                value={username}
                onChange={(e) => setUsername(e.target.value)}
                className="w-full bg-[#070a12]/80 border border-white/[0.1] rounded-2xl pl-10 pr-4 py-3 text-xs sm:text-sm text-foreground focus:outline-none focus:ring-2 focus:ring-cyan-500/50 focus:border-cyan-500 font-medium"
                required
                disabled={isLoading}
              />
            </div>
          </div>

          <div className="space-y-1.5">
            <label className="text-[11px] font-bold uppercase tracking-wider text-foreground/70">
              Password
            </label>
            <div className="relative">
              <div className="absolute left-3.5 top-1/2 -translate-y-1/2 text-foreground/40">
                <Lock size={18} />
              </div>
              <input
                id="password"
                type={showPassword ? "text" : "password"}
                placeholder="Enter password (Default: 777)"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                className="w-full bg-[#070a12]/80 border border-white/[0.1] rounded-2xl pl-10 pr-11 py-3 text-xs sm:text-sm text-foreground focus:outline-none focus:ring-2 focus:ring-cyan-500/50 focus:border-cyan-500 font-medium"
                required
                disabled={isLoading}
              />
              <button
                type="button"
                onClick={() => setShowPassword(!showPassword)}
                className="absolute right-3.5 top-1/2 -translate-y-1/2 text-foreground/40 hover:text-foreground transition-colors"
                tabIndex={-1}
              >
                {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
              </button>
            </div>
          </div>

          {isRegistering && (
            <div className="space-y-1.5 animate-in slide-in-from-top-2">
              <label className="text-[11px] font-bold uppercase tracking-wider text-foreground/70">
                Confirm Password
              </label>
              <div className="relative">
                <div className="absolute left-3.5 top-1/2 -translate-y-1/2 text-foreground/40">
                  <Lock size={18} />
                </div>
                <input
                  id="confirmPassword"
                  type={showPassword ? "text" : "password"}
                  placeholder="Confirm password"
                  value={confirmPassword}
                  onChange={(e) => setConfirmPassword(e.target.value)}
                  className="w-full bg-[#070a12]/80 border border-white/[0.1] rounded-2xl pl-10 pr-11 py-3 text-xs sm:text-sm text-foreground focus:outline-none focus:ring-2 focus:ring-cyan-500/50 focus:border-cyan-500 font-medium"
                  required={isRegistering}
                  disabled={isLoading}
                />
              </div>
            </div>
          )}

          {error && (
            <div className="p-3 bg-red-500/10 border border-red-500/30 rounded-xl text-red-400 text-xs text-center animate-in fade-in">
              {error}
            </div>
          )}
          {successMsg && (
            <div className="p-3 bg-emerald-500/10 border border-emerald-500/30 rounded-xl text-emerald-400 text-xs text-center animate-in fade-in">
              {successMsg}
            </div>
          )}

          <button
            type="submit"
            disabled={isLoading || !password || !username || (isRegistering && !confirmPassword)}
            className="w-full mt-2 bg-gradient-to-r from-amber-500 via-amber-400 to-yellow-500 hover:from-amber-400 hover:to-yellow-400 text-black font-extrabold py-3.5 rounded-2xl transition-all duration-300 shadow-[0_0_20px_rgba(245,158,11,0.3)] hover:shadow-[0_0_30px_rgba(245,158,11,0.5)] flex items-center justify-center gap-2 disabled:opacity-60 disabled:cursor-not-allowed text-sm"
          >
            {isLoading ? (
              <Loader2 size={18} className="animate-spin text-black" />
            ) : isRegistering ? (
              <><UserPlus size={18} /> Register Operator Account</>
            ) : (
              <><LogIn size={18} /> Login to 777 Auditor</>
            )}
          </button>
        </form>

        <div className="mt-6 text-center">
          <button
            type="button"
            onClick={handleToggleMode}
            disabled={isLoading}
            className="text-xs text-cyan-400 hover:text-cyan-300 transition-colors font-semibold hover:underline"
          >
            {isRegistering ? "Already have an account? Sign in" : "Need a new operator account? Register"}
          </button>
        </div>
      </div>
    </div>
  );
}
