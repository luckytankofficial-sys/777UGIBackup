const http = require('http');
const fs = require('fs');
const path = require('path');
const { syncApks } = require('./sync-apks.cjs');

const PORT = process.env.PORT || 3003;
const WEB_DIR = __dirname;

// Run initial sync of latest APKs
try {
  syncApks();
} catch (e) {
  console.warn('[Sync Error]:', e.message);
}

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.js': 'application/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.gif': 'image/gif',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.webp': 'image/webp',
  '.apk': 'application/vnd.android.package-archive',
};

function serveApk(req, res, filePath, downloadName) {
  try {
    if (!fs.existsSync(filePath)) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      return res.end('APK file not found on server.');
    }

    const stat = fs.statSync(filePath);
    const fileSize = stat.size;

    if (req && req.socket) {
      try {
        req.socket.setTimeout(0);
        req.socket.setKeepAlive(true, 10000);
        req.socket.setNoDelay(true);
      } catch (_) {}
    }

    const mtimeMs = Math.floor(stat.mtimeMs);
    const etag = `W/"${fileSize.toString(16)}-${mtimeMs.toString(16)}"`;
    const lastModified = stat.mtime.toUTCString();
    const cacheHeader = 'public, max-age=86400, s-maxage=604800, stale-while-revalidate=86400';

    // Range support
    const rangeHeader = req ? req.headers.range : null;
    if (rangeHeader) {
      const match = rangeHeader.match(/bytes\s*=\s*(\d*)\s*-\s*(\d*)/i);
      if (match) {
        let start = match[1] ? parseInt(match[1], 10) : NaN;
        let end = match[2] ? parseInt(match[2], 10) : NaN;

        if (isNaN(start) && !isNaN(end)) {
          start = Math.max(0, fileSize - end);
          end = fileSize - 1;
        } else if (!isNaN(start) && isNaN(end)) {
          end = fileSize - 1;
        }

        if (!isNaN(start) && !isNaN(end) && start >= 0 && start < fileSize && end >= start && end < fileSize) {
          const chunkLength = end - start + 1;
          res.writeHead(206, {
            'Content-Range': `bytes ${start}-${end}/${fileSize}`,
            'Accept-Ranges': 'bytes',
            'Content-Length': chunkLength,
            'Content-Type': 'application/vnd.android.package-archive',
            'Content-Disposition': `attachment; filename="${downloadName}"`,
            'Access-Control-Allow-Origin': '*',
            'ETag': etag,
            'Last-Modified': lastModified,
            'Cache-Control': cacheHeader,
            'Connection': 'keep-alive',
          });
          const stream = fs.createReadStream(filePath, { start, end, highWaterMark: 256 * 1024 });
          stream.on('error', () => { if (!res.headersSent) res.writeHead(500); res.end(); });
          res.on('close', () => { if (!res.writableEnded) stream.destroy(); });
          return stream.pipe(res);
        }
      }
    }

    res.writeHead(200, {
      'Content-Type': 'application/vnd.android.package-archive',
      'Content-Length': stat.size,
      'Accept-Ranges': 'bytes',
      'Content-Disposition': `attachment; filename="${downloadName}"`,
      'ETag': etag,
      'Last-Modified': lastModified,
      'Cache-Control': cacheHeader,
      'Access-Control-Allow-Origin': '*',
      'Connection': 'keep-alive',
    });
    const readStream = fs.createReadStream(filePath, { highWaterMark: 256 * 1024 });
    readStream.on('error', () => { if (!res.headersSent) res.writeHead(500); res.end(); });
    res.on('close', () => { if (!res.writableEnded) readStream.destroy(); });
    readStream.pipe(res);
  } catch (err) {
    if (!res.headersSent) res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Error serving APK: ' + err.message);
  }
}

function getAppMetadata() {
  const sellerPath = path.join(WEB_DIR, 'download', 'seller-app.apk');
  const partnerPath = path.join(WEB_DIR, 'download', 'partner-app.apk');
  const auditorPath = path.join(WEB_DIR, 'download', 'crypto-auditor.apk');

  const apps = [
    {
      id: 'seller',
      name: '777 Seller App',
      tagline: 'Merchant Trading & Instant Settlement',
      version: 'v2.4.0',
      badge: 'Stable Release',
      size: fs.existsSync(sellerPath) ? (fs.statSync(sellerPath).size / (1024 * 1024)).toFixed(1) + ' MB' : '62.9 MB',
      downloadUrl: '/download/seller-app.apk',
      downloadName: '777_Seller_App.apk',
      icon: '/assets/777logo.png',
      themeColor: '#10b981',
      updatedAt: fs.existsSync(sellerPath) ? fs.statSync(sellerPath).mtime.toISOString().split('T')[0] : '2026-10-30',
      highlights: [
        'Zero-Slippage USDT Deposit & Sales',
        'Direct IMPS & UPI INR Auto-Payout',
        'Official 777 Secure Escrow Engine'
      ]
    },
    {
      id: 'partner',
      name: '777 Partner App',
      tagline: 'Agent & Merchant Network Desk',
      version: 'v2.1.0',
      badge: 'Stable Release',
      size: fs.existsSync(partnerPath) ? (fs.statSync(partnerPath).size / (1024 * 1024)).toFixed(1) + ' MB' : '55.9 MB',
      downloadUrl: '/download/partner-app.apk',
      downloadName: '777_Partner_App.apk',
      icon: '/assets/partner_logo.jpeg',
      themeColor: '#0284c7',
      updatedAt: fs.existsSync(partnerPath) ? fs.statSync(partnerPath).mtime.toISOString().split('T')[0] : '2026-10-30',
      highlights: [
        'Instant Merchant Link Onboarding',
        'Real-time Multi-Tier Commission Ledger',
        'Automated Sunday Bank Settlements'
      ]
    }
  ];

  if (fs.existsSync(auditorPath)) {
    apps.push({
      id: 'crypto-auditor',
      name: '777 Crypto Auditor',
      tagline: 'Smart Contract & Transaction Security',
      version: 'v1.0.0',
      badge: 'New Release',
      size: (fs.statSync(auditorPath).size / (1024 * 1024)).toFixed(1) + ' MB',
      downloadUrl: '/download/crypto-auditor.apk',
      downloadName: '777_Crypto_Auditor.apk',
      icon: '/assets/777logo.png',
      themeColor: '#8b5cf6',
      updatedAt: fs.statSync(auditorPath).mtime.toISOString().split('T')[0],
      highlights: [
        'Automated Transaction Audit & Flow',
        'On-Chain Risk & Fraud Detection',
        'Real-time Telegram & Desk Alerting'
      ]
    });
  }

  return apps;
}

const server = http.createServer((req, res) => {
  const reqUrl = req.url.split('?')[0];

  // API Endpoint for dynamic app metadata
  if (reqUrl === '/api/apps') {
    res.writeHead(200, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
      'Cache-Control': 'no-cache'
    });
    return res.end(JSON.stringify({ success: true, apps: getAppMetadata() }));
  }

  // APK Download Endpoints
  // 1. Seller App
  if (
    reqUrl === '/download/seller-app.apk' ||
    reqUrl === '/download/seller-app' ||
    reqUrl === '/download/777_Seller_App.apk' ||
    reqUrl === '/seller'
  ) {
    const p = path.join(WEB_DIR, 'download', 'seller-app.apk');
    return serveApk(req, res, p, '777_Seller_App.apk');
  }

  // 2. Partner App
  if (
    reqUrl === '/download/partner-app.apk' ||
    reqUrl === '/download/partner-app' ||
    reqUrl === '/download/777_Partner_App.apk' ||
    reqUrl === '/partner'
  ) {
    const p = path.join(WEB_DIR, 'download', 'partner-app.apk');
    return serveApk(req, res, p, '777_Partner_App.apk');
  }

  // 3. Crypto Auditor (Leo / Future)
  if (
    reqUrl === '/download/crypto-auditor.apk' ||
    reqUrl === '/download/crypto-auditor' ||
    reqUrl === '/download/777_Crypto_Auditor.apk' ||
    reqUrl === '/auditor' ||
    reqUrl === '/leo'
  ) {
    const p = path.join(WEB_DIR, 'download', 'crypto-auditor.apk');
    return serveApk(req, res, p, '777_Crypto_Auditor.apk');
  }

  // 4. Messenger App
  if (
    reqUrl === '/download/messenger-app.apk' ||
    reqUrl === '/download/777_Messenger_App.apk' ||
    reqUrl === '/download/messenger-app' ||
    reqUrl === '/messenger'
  ) {
    const p = path.join(WEB_DIR, 'download', '777_Messenger_App.apk');
    return serveApk(req, res, p, '777_Messenger_App.apk');
  }

  let filePath = path.join(WEB_DIR, reqUrl === '/' ? 'index.html' : reqUrl);

  fs.stat(filePath, (err, stats) => {
    if (err || !stats.isFile()) {
      filePath = path.join(WEB_DIR, 'index.html');
    }

    const ext = path.extname(filePath).toLowerCase();
    const contentType = MIME_TYPES[ext] || 'application/octet-stream';

    if (ext === '.apk') {
      const fileName = path.basename(filePath);
      return serveApk(req, res, filePath, fileName);
    }

    fs.readFile(filePath, (err, content) => {
      if (err) {
        res.writeHead(500);
        return res.end('Server Error');
      }
      res.writeHead(200, {
        'Content-Type': contentType,
        'Access-Control-Allow-Origin': '*',
      });
      res.end(content, 'utf-8');
    });
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 777 Asset Download Hub running at http://localhost:${PORT}`);
});
