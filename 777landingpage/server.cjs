const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = 5173;
const BACKEND_PORT = 5001;
const WEB_DIR = __dirname;

const MIME_TYPES = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.jpeg': 'image/jpeg',
  '.webp': 'image/webp',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.apk': 'application/vnd.android.package-archive',
  '.ttf': 'font/ttf',
  '.woff': 'font/woff',
  '.woff2': 'font/woff2'
};

function serveApk(res, apkPath, filename) {
  if (!fs.existsSync(apkPath)) {
    res.writeHead(404, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ error: 'APK not found' }));
  }

  const stat = fs.statSync(apkPath);
  res.writeHead(200, {
    'Content-Type': 'application/vnd.android.package-archive',
    'Content-Disposition': `attachment; filename="${filename}"`,
    'Content-Length': stat.size,
    'Access-Control-Allow-Origin': '*',
    'Cache-Control': 'no-cache'
  });

  const stream = fs.createReadStream(apkPath);
  stream.pipe(res);
}

const server = http.createServer((req, res) => {
  const reqUrl = req.url.split('?')[0];

  // 1. Proxy API requests to backend
  if (reqUrl.startsWith('/api/')) {
    const proxyReq = http.request({
      hostname: '127.0.0.1',
      port: BACKEND_PORT,
      path: req.url,
      method: req.method,
      headers: {
        ...req.headers,
        host: `127.0.0.1:${BACKEND_PORT}`
      }
    }, (proxyRes) => {
      res.writeHead(proxyRes.statusCode, proxyRes.headers);
      proxyRes.pipe(res);
    });

    proxyReq.on('error', (err) => {
      console.error('[Landing Proxy Error]:', err.message);
      res.writeHead(502, { 'Content-Type': 'application/json', 'Access-Control-Allow-Origin': '*' });
      res.end(JSON.stringify({ error: 'Backend service unavailable. Please ensure backend is running.' }));
    });

    req.pipe(proxyReq);
    return;
  }

  // 2. Direct APK Download Routes
  if (reqUrl === '/download/seller-app.apk' || reqUrl === '/download/seller-app' || reqUrl === '/download/777_Seller_App.apk') {
    const candidatePaths = [
      path.join(WEB_DIR, 'download', 'seller-app.apk'),
      path.join(WEB_DIR, '..', '777seller', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(WEB_DIR, '..', '777seller', 'backend', 'public', '777_Seller_App.apk')
    ];
    for (const p of candidatePaths) {
      if (fs.existsSync(p)) {
        return serveApk(res, p, '777_Seller_App.apk');
      }
    }
    res.writeHead(404, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ error: 'Seller APK not found' }));
  }

  if (reqUrl === '/download/partner-app.apk' || reqUrl === '/download/partner-app' || reqUrl === '/download/777_Partner_App.apk') {
    const candidatePaths = [
      path.join(WEB_DIR, 'download', 'partner-app.apk'),
      path.join(WEB_DIR, '..', '777partner', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(WEB_DIR, '..', '777seller', 'backend', 'public', '777_Partner_App.apk')
    ];
    for (const p of candidatePaths) {
      if (fs.existsSync(p)) {
        return serveApk(res, p, '777_Partner_App.apk');
      }
    }
    res.writeHead(404, { 'Content-Type': 'application/json' });
    return res.end(JSON.stringify({ error: 'Partner APK not found' }));
  }

  // 3. Static File Serving
  let filePath = path.join(WEB_DIR, reqUrl === '/' ? 'index.html' : reqUrl);

  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    filePath = path.join(WEB_DIR, 'index.html');
  }

  const ext = path.extname(filePath).toLowerCase();
  const contentType = MIME_TYPES[ext] || 'application/octet-stream';

  if (ext === '.apk') {
    return serveApk(res, filePath, path.basename(filePath));
  }

  fs.readFile(filePath, (err, content) => {
    if (err) {
      res.writeHead(500);
      res.end('Error loading file');
    } else {
      res.writeHead(200, {
        'Content-Type': contentType,
        'Access-Control-Allow-Origin': '*',
        'Cache-Control': 'no-cache'
      });
      res.end(content);
    }
  });
});

server.listen(PORT, '0.0.0.0', () => {
  console.log(`🚀 777 Landing Page running on http://localhost:${PORT}`);
});
