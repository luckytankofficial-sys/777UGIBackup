import type { Metadata } from "next";
import { Plus_Jakarta_Sans, Outfit } from "next/font/google";
import "./globals.css";
import Header from "@/components/Header";
import Footer from "@/components/Footer";
import { ThemeProvider } from "@/components/ThemeProvider";

const plusJakartaSans = Plus_Jakarta_Sans({
  subsets: ["latin"],
  variable: "--font-sans",
});

const outfit = Outfit({
  subsets: ["latin"],
  variable: "--font-heading",
});

export const viewport = {
  themeColor: "#070a12",
  width: "device-width",
  initialScale: 1,
  maximumScale: 1,
  userScalable: false,
};

export const metadata: Metadata = {
  title: "777 Crypto Auditor • Multi-Chain & Flash ID Shield",
  description: "Official 777 Blockchain Transaction Auditor, Token Whitelist Verifier & Anti-Flash ID Protocol.",
  manifest: "/manifest.json",
  icons: {
    icon: '/Logo2.png',
    shortcut: '/Logo2.png',
    apple: '/Logo2.png',
  },
};

export default function RootLayout({
  children,
}: Readonly<{
  children: React.ReactNode;
}>) {
  return (
    <html lang="en" suppressHydrationWarning className={`${plusJakartaSans.variable} ${outfit.variable}`}>
      <body
        className={`${plusJakartaSans.className} min-h-screen flex flex-col bg-background text-foreground antialiased relative overflow-x-hidden`}
      >
        <ThemeProvider
          attribute="class"
          defaultTheme="dark"
          enableSystem
          disableTransitionOnChange
        >
          {/* Ambient Lighting Accents */}
          <div className="fixed top-0 left-1/2 -translate-x-1/2 w-[900px] h-[350px] bg-gradient-to-b from-amber-500/10 via-cyan-500/8 to-transparent rounded-full blur-[120px] -z-10 pointer-events-none" />
          <div className="fixed -bottom-40 right-0 w-[500px] h-[400px] bg-cyan-500/5 rounded-full blur-[140px] -z-10 pointer-events-none" />
          
          <Header />
          <main className="flex-1 flex flex-col relative z-10">
            {children}
          </main>
          <Footer />
        </ThemeProvider>
      </body>
    </html>
  );
}
