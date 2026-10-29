const { spawn } = require('child_process');
const http = require('http');
const https = require('https');
const os = require('os');

class PublicTunnelManager {
  constructor() {
    this.publicUrl = process.env.PUBLIC_PORTAL_URL || '';
    this.tunnelProcess = null;
    this.localtunnelInstance = null;
    this.isStarting = false;
    this.reconnectTimer = null;
    this.keepAliveTimer = null;
    this.port = process.env.PORT || 5001;
    this.listeners = [];
    this.provider = 'none'; // 'static' | 'localhost.run' | 'localtunnel' | 'lan'
  }

  getPublicUrl() {
    if (this.publicUrl && this.publicUrl.trim().length > 0) {
      return this.publicUrl.trim().replace(/\/+$/, '');
    }
    return '';
  }

  setExplicitUrl(url) {
    if (url && typeof url === 'string') {
      this.publicUrl = url.trim().replace(/\/+$/, '');
      this.provider = 'static';
      this.notifyListeners(this.publicUrl);
    }
  }

  onUrlReady(callback) {
    if (this.publicUrl) {
      callback(this.publicUrl);
    }
    this.listeners.push(callback);
  }

  notifyListeners(url) {
    for (const listener of this.listeners) {
      try {
        listener(url);
      } catch (e) {
        console.error('[Tunnel] Listener error:', e.message);
      }
    }
  }

  getLocalIp() {
    const interfaces = os.networkInterfaces();
    for (const name of Object.keys(interfaces)) {
      for (const iface of interfaces[name]) {
        if ('IPv4' === iface.family && !iface.internal) {
          return iface.address;
        }
      }
    }
    return '127.0.0.1';
  }

  start(port = 5001) {
    this.port = port;

    // 1. If explicit production portal URL or Cloud URL is provided in env, use it directly
    const autoCloudUrl = process.env.PUBLIC_PORTAL_URL ||
      process.env.RENDER_EXTERNAL_URL ||
      (process.env.RAILWAY_PUBLIC_DOMAIN ? `https://${process.env.RAILWAY_PUBLIC_DOMAIN}` : '') ||
      (process.env.RAILWAY_STATIC_URL ? `https://${process.env.RAILWAY_STATIC_URL}` : '');

    if (autoCloudUrl && autoCloudUrl.startsWith('http')) {
      this.publicUrl = autoCloudUrl.trim().replace(/\/+$/, '');
      this.provider = 'static';
      console.log(`🌐 [Public URL] Using cloud environment URL: ${this.publicUrl}`);
      this.notifyListeners(this.publicUrl);
      return Promise.resolve(this.publicUrl);
    }

    if (this.tunnelProcess || this.localtunnelInstance || this.isStarting) {
      return Promise.resolve(this.publicUrl);
    }

    this.isStarting = true;
    console.log(`🚀 [Tunnel] Initializing public internet gateway on port ${this.port}...`);

    return new Promise((resolve) => {
      this.tryLocalhostRun(resolve);
    });
  }

  tryLocalhostRun(resolve) {
    let resolved = false;
    let fallbackTimer = null;

    const sshArgs = [
      '-R', `80:localhost:${this.port}`,
      '-o', 'StrictHostKeyChecking=no',
      '-o', 'UserKnownHostsFile=/dev/null',
      '-o', 'ServerAliveInterval=15',
      '-o', 'ServerAliveCountMax=3',
      '-o', 'ExitOnForwardFailure=yes',
      'nokey@localhost.run'
    ];

    try {
      this.tunnelProcess = spawn('ssh', sshArgs, {
        stdio: ['ignore', 'pipe', 'pipe']
      });
    } catch (err) {
      console.warn('[Tunnel] Could not launch SSH for localhost.run:', err.message);
      return this.tryLocaltunnel(resolve);
    }

    const handleOutput = (data) => {
      const text = data.toString();
      // Look for URL pattern: https://<subdomain>.lhr.life
      const match = text.match(/https:\/\/[a-zA-Z0-9-]+\.lhr\.life/);
      if (match && match[0]) {
        if (fallbackTimer) {
          clearTimeout(fallbackTimer);
          fallbackTimer = null;
        }

        const detectedUrl = match[0].trim();
        if (this.publicUrl === detectedUrl && this.provider === 'localhost.run') {
          return; // already active and notified
        }

        this.publicUrl = detectedUrl;
        this.provider = 'localhost.run';
        this.isStarting = false;

        this.logGatewayReady(this.publicUrl, 'localhost.run (Direct Mobile/Web HTTPS)');
        this.notifyListeners(this.publicUrl);
        this.startKeepAlive();

        if (!resolved) {
          resolved = true;
          resolve(this.publicUrl);
        }
      }
    };

    this.tunnelProcess.stdout.on('data', handleOutput);
    this.tunnelProcess.stderr.on('data', handleOutput);

    this.tunnelProcess.on('error', (err) => {
      console.warn('[Tunnel] SSH process error:', err.message);
      if (fallbackTimer) clearTimeout(fallbackTimer);
      if (!resolved && this.provider !== 'localhost.run') {
        resolved = true;
        this.tryLocaltunnel(resolve);
      }
    });

    this.tunnelProcess.on('close', (code) => {
      console.log(`[Tunnel] SSH session ended (code: ${code}). Reconnecting in 3s...`);
      this.tunnelProcess = null;
      this.isStarting = false;
      this.stopKeepAlive();
      if (fallbackTimer) clearTimeout(fallbackTimer);
      clearTimeout(this.reconnectTimer);
      this.reconnectTimer = setTimeout(() => {
        this.start(this.port);
      }, 3000);
    });

    // 12s fallback timeout only if localhost.run doesn't connect
    fallbackTimer = setTimeout(() => {
      if (!resolved && !this.publicUrl) {
        console.warn('[Tunnel] localhost.run handshake timeout; attempting localtunnel fallback...');
        if (this.tunnelProcess) {
          try { this.tunnelProcess.kill('SIGTERM'); } catch (_) {}
          this.tunnelProcess = null;
        }
        this.tryLocaltunnel(resolve);
      }
    }, 12000);
  }

  async tryLocaltunnel(resolve) {
    if (this.publicUrl && this.provider === 'localhost.run') return;

    try {
      const localtunnel = require('localtunnel');
      console.log('[Tunnel] Starting localtunnel fallback provider...');
      const tunnel = await localtunnel({ port: this.port });
      this.localtunnelInstance = tunnel;
      this.publicUrl = tunnel.url;
      this.provider = 'localtunnel';
      this.isStarting = false;

      this.logGatewayReady(this.publicUrl, 'localtunnel (loca.lt HTTPS)');
      this.notifyListeners(this.publicUrl);
      this.startKeepAlive();
      resolve(this.publicUrl);

      tunnel.on('close', () => {
        console.log('[Tunnel] Localtunnel closed. Reconnecting in 3s...');
        this.localtunnelInstance = null;
        this.stopKeepAlive();
        clearTimeout(this.reconnectTimer);
        this.reconnectTimer = setTimeout(() => this.start(this.port), 3000);
      });

      tunnel.on('error', (err) => {
        console.warn('[Tunnel] Localtunnel error:', err.message);
      });
    } catch (e) {
      console.warn('[Tunnel] Localtunnel also unavailable:', e.message);
      const lanUrl = `http://${this.getLocalIp()}:${this.port}`;
      this.publicUrl = lanUrl;
      this.provider = 'lan';
      this.isStarting = false;
      this.logGatewayReady(this.publicUrl, 'LAN Network Fallback');
      this.notifyListeners(this.publicUrl);
      resolve(this.publicUrl);
    }
  }

  logGatewayReady(url, providerName) {
    console.log(`\n============================================================`);
    console.log(`🌍 PUBLIC NETWORK GATEWAY ONLINE! (Accessible on Any Network)`);
    console.log(`📡 Provider:     ${providerName}`);
    console.log(`🔗 Portal URL:   ${url}`);
    console.log(`📲 Seller Signup: ${url}/signup`);
    console.log(`📥 Download APK:  ${url}/download/seller-app.apk`);
    console.log(`============================================================\n`);
  }

  startKeepAlive() {
    this.stopKeepAlive();
    // Ping public URL every 25 seconds to keep tunnel TCP connection active
    this.keepAliveTimer = setInterval(() => {
      if (!this.publicUrl || !this.publicUrl.startsWith('https://')) return;
      try {
        const req = https.get(`${this.publicUrl}/health`, { timeout: 8000 }, (res) => {
          res.resume(); // discard response data
        });
        req.on('error', () => {});
      } catch (_) {}
    }, 25000);
  }

  stopKeepAlive() {
    if (this.keepAliveTimer) {
      clearInterval(this.keepAliveTimer);
      this.keepAliveTimer = null;
    }
  }

  stop() {
    clearTimeout(this.reconnectTimer);
    this.stopKeepAlive();
    if (this.tunnelProcess) {
      try {
        this.tunnelProcess.kill('SIGTERM');
      } catch (_) {}
      this.tunnelProcess = null;
    }
    if (this.localtunnelInstance) {
      try {
        this.localtunnelInstance.close();
      } catch (_) {}
      this.localtunnelInstance = null;
    }
  }
}

const tunnelInstance = new PublicTunnelManager();
module.exports = tunnelInstance;
