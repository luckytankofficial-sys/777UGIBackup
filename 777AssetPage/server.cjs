const http = require('http');
const fs = require('fs');
const path = require('path');

const PORT = process.env.PORT || 3003;
const WEB_DIR = __dirname;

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

function serveApk(res, filePath, downloadName) {
  try {
    const stat = fs.statSync(filePath);
    res.writeHead(200, {
      'Content-Type': 'application/vnd.android.package-archive',
      'Content-Length': stat.size,
      'Content-Disposition': `attachment; filename="${downloadName}"`,
      'Cache-Control': 'no-store, no-cache, must-revalidate, proxy-revalidate, max-age=0',
      'Access-Control-Allow-Origin': '*',
    });
    const readStream = fs.createReadStream(filePath);
    readStream.pipe(res);
  } catch (err) {
    res.writeHead(404, { 'Content-Type': 'text/plain' });
    res.end('APK file not found on server.');
  }
}

const server = http.createServer((req, res) => {
  const reqUrl = req.url.split('?')[0];

  // Specific APK Download endpoints
  if (reqUrl === '/download/seller-app.apk' || reqUrl === '/download/seller-app' || reqUrl === '/download/777_Seller_App.apk') {
    const p = path.join(WEB_DIR, 'download', 'seller-app.apk');
    return serveApk(res, p, '777_Seller_App.apk');
  }

  if (reqUrl === '/download/partner-app.apk' || reqUrl === '/download/partner-app' || reqUrl === '/download/777_Partner_App.apk') {
    const p = path.join(WEB_DIR, 'download', 'partner-app.apk');
    return serveApk(res, p, '777_Partner_App.apk');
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
      return serveApk(res, filePath, fileName);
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
