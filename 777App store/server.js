const http = require('http');
const fs = require('fs');
const path = require('path');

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

function serveFile(req, res, filePath, downloadName, contentType) {
  try {
    if (!fs.existsSync(filePath)) {
      res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
      return res.end('File not found: ' + path.basename(filePath));
    }

    const stat = fs.statSync(filePath);
    const fileSize = stat.size;
    const isApk = contentType.includes('apk') || filePath.endsWith('.apk');

    // Optimize underlying TCP socket for large binary streaming
    if (req.socket) {
      try {
        req.socket.setTimeout(0);
        req.socket.setKeepAlive(true, 10000);
        req.socket.setNoDelay(true);
      } catch (_) {}
    }

    // Strong RFC-compliant validators for resumption
    const mtimeMs = Math.floor(stat.mtimeMs);
    const etag = `W/"${fileSize.toString(16)}-${mtimeMs.toString(16)}"`;
    const lastModified = stat.mtime.toUTCString();

    const cacheHeader = isApk
      ? 'public, max-age=86400, s-maxage=604800, stale-while-revalidate=86400'
      : 'public, max-age=3600';

    // Conditional GET (304 Not Modified)
    const ifNoneMatch = req.headers['if-none-match'];
    const ifModifiedSince = req.headers['if-modified-since'];
    if (
      (ifNoneMatch && ifNoneMatch === etag) ||
      (ifModifiedSince && new Date(ifModifiedSince) >= new Date(lastModified))
    ) {
      res.writeHead(304, {
        'ETag': etag,
        'Last-Modified': lastModified,
        'Cache-Control': cacheHeader,
        'Access-Control-Allow-Origin': '*',
      });
      return res.end();
    }

    // Handle HTTP 206 Range requests (Critical for Android Download Manager / Chrome resumption)
    const rangeHeader = req.headers.range;
    if (rangeHeader && isApk) {
      // If-Range validation: only serve partial content if validator matches
      const ifRange = req.headers['if-range'];
      let rangeValid = true;
      if (ifRange) {
        rangeValid = (ifRange === etag || ifRange === lastModified);
      }

      if (rangeValid) {
        const match = rangeHeader.match(/bytes\s*=\s*(\d*)\s*-\s*(\d*)/i);
        if (match) {
          let start = match[1] ? parseInt(match[1], 10) : NaN;
          let end = match[2] ? parseInt(match[2], 10) : NaN;

          if (isNaN(start) && !isNaN(end)) {
            // Suffix range: bytes=-500 means last 500 bytes
            start = Math.max(0, fileSize - end);
            end = fileSize - 1;
          } else if (!isNaN(start) && isNaN(end)) {
            // Open-ended range: bytes=500-
            end = fileSize - 1;
          }

          if (
            !isNaN(start) &&
            !isNaN(end) &&
            start >= 0 &&
            start < fileSize &&
            end >= start &&
            end < fileSize
          ) {
            const chunkLength = end - start + 1;
            const headers = {
              'Content-Range': `bytes ${start}-${end}/${fileSize}`,
              'Accept-Ranges': 'bytes',
              'Content-Length': chunkLength,
              'Content-Type': contentType,
              'Content-Disposition': `attachment; filename="${downloadName}"`,
              'Access-Control-Allow-Origin': '*',
              'ETag': etag,
              'Last-Modified': lastModified,
              'Cache-Control': cacheHeader,
              'Connection': 'keep-alive',
            };

            res.writeHead(206, headers);
            const stream = fs.createReadStream(filePath, { start, end, highWaterMark: 256 * 1024 });

            stream.on('error', () => {
              if (!res.headersSent) res.writeHead(500);
              res.end();
            });

            req.on('aborted', () => {
              try { stream.destroy(); } catch (_) {}
            });
            res.on('close', () => {
              if (!res.writableEnded) {
                try { stream.destroy(); } catch (_) {}
              }
            });

            return stream.pipe(res);
          } else {
            res.writeHead(416, {
              'Content-Range': `bytes */${fileSize}`,
              'Access-Control-Allow-Origin': '*',
            });
            return res.end();
          }
        }
      }
    }

    // Standard 200 OK Response with High-Throughput Stream
    const headers = {
      'Content-Type': contentType,
      'Content-Length': fileSize,
      'Accept-Ranges': 'bytes',
      'Access-Control-Allow-Origin': '*',
      'ETag': etag,
      'Last-Modified': lastModified,
      'Cache-Control': cacheHeader,
      'Connection': 'keep-alive',
    };

    if (isApk) {
      headers['Content-Disposition'] = `attachment; filename="${downloadName}"`;
    }

    res.writeHead(200, headers);
    const readStream = fs.createReadStream(filePath, { highWaterMark: 256 * 1024 });

    readStream.on('error', () => {
      if (!res.headersSent) res.writeHead(500);
      res.end();
    });

    req.on('aborted', () => {
      try { readStream.destroy(); } catch (_) {}
    });
    res.on('close', () => {
      if (!res.writableEnded) {
        try { readStream.destroy(); } catch (_) {}
      }
    });

    readStream.pipe(res);
  } catch (err) {
    if (!res.headersSent) res.writeHead(500, { 'Content-Type': 'text/plain; charset=utf-8' });
    res.end('Server error: ' + err.message);
  }
}

function getApkPath(filename) {
  const candidates = [
    path.join(WEB_DIR, 'download', filename),
    path.join(WEB_DIR, 'public', 'download', filename),
  ];
  for (const c of candidates) {
    if (fs.existsSync(c)) return c;
  }
  return candidates[0];
}

function handler(req, res) {
  let reqPath = (req.url || '/').split('?')[0];

  // APK download routes
  if (
    reqPath === '/download/seller-app.apk' ||
    reqPath === '/download/777_Seller_App.apk' ||
    reqPath === '/download/seller-app' ||
    reqPath === '/seller'
  ) {
    return serveFile(
      req,
      res,
      getApkPath('seller-app.apk'),
      '777_Seller_App.apk',
      'application/vnd.android.package-archive'
    );
  }

  if (
    reqPath === '/download/partner-app.apk' ||
    reqPath === '/download/777_Partner_App.apk' ||
    reqPath === '/download/partner-app' ||
    reqPath === '/partner'
  ) {
    return serveFile(
      req,
      res,
      getApkPath('partner-app.apk'),
      '777_Partner_App.apk',
      'application/vnd.android.package-archive'
    );
  }

  if (
    reqPath === '/download/crypto-auditor.apk' ||
    reqPath === '/download/777_Crypto_Auditor.apk' ||
    reqPath === '/download/crypto-auditor' ||
    reqPath === '/auditor'
  ) {
    return serveFile(
      req,
      res,
      getApkPath('crypto-auditor.apk'),
      '777_Crypto_Auditor.apk',
      'application/vnd.android.package-archive'
    );
  }

  if (
    reqPath === '/download/messenger-app.apk' ||
    reqPath === '/download/777_Messenger_App.apk' ||
    reqPath === '/download/messenger-app' ||
    reqPath === '/messenger'
  ) {
    return serveFile(
      req,
      res,
      getApkPath('777_Messenger_App.apk'),
      '777_Messenger_App.apk',
      'application/vnd.android.package-archive'
    );
  }

  // Favicon handler
  if (reqPath === '/favicon.ico' || reqPath === '/favicon.png') {
    const icoPath = path.join(WEB_DIR, 'favicon.ico');
    if (fs.existsSync(icoPath)) {
      return serveFile(req, res, icoPath, 'favicon.ico', 'image/x-icon');
    }
    return serveFile(req, res, path.join(WEB_DIR, '777logo.png'), 'favicon.png', 'image/png');
  }

  // API apps endpoint
  if (reqPath === '/api/apps') {
    res.writeHead(200, {
      'Content-Type': 'application/json; charset=utf-8',
      'Access-Control-Allow-Origin': '*',
    });
    return res.end(
      JSON.stringify({
        updatedAt: new Date().toISOString(),
        apps: [
          {
            id: 'seller',
            name: '777 Seller App',
            size: '62.9 MB',
            version: 'v2.4.0',
            downloadUrl: '/download/seller-app.apk',
          },
          {
            id: 'partner',
            name: '777 Partner App',
            size: '56.0 MB',
            version: 'v2.1.0',
            downloadUrl: '/download/partner-app.apk',
          },
          {
            id: 'auditor',
            name: '777 Crypto Auditor',
            size: '57.3 MB',
            version: 'v1.0.0',
            downloadUrl: '/download/crypto-auditor.apk',
          },
          {
            id: 'messenger',
            name: 'Triple 7 Messenger',
            status: 'coming_soon',
            badge: 'Coming Soon',
            version: 'v1.0.0',
            size: 'Coming Soon',
          },
        ],
      })
    );
  }

  // Static root fallback
  if (reqPath === '/' || reqPath === '') {
    reqPath = '/index.html';
  }

  const safePath = path.normalize(path.join(WEB_DIR, reqPath));
  if (!safePath.startsWith(WEB_DIR)) {
    res.writeHead(403);
    return res.end('Forbidden');
  }

  if (fs.existsSync(safePath) && !fs.statSync(safePath).isDirectory()) {
    const ext = path.extname(safePath).toLowerCase();
    const contentType = MIME_TYPES[ext] || 'application/octet-stream';
    return serveFile(req, res, safePath, path.basename(safePath), contentType);
  }

  // Fallback to index.html
  const indexPath = path.join(WEB_DIR, 'index.html');
  if (fs.existsSync(indexPath)) {
    return serveFile(req, res, indexPath, 'index.html', 'text/html; charset=utf-8');
  }

  res.writeHead(404, { 'Content-Type': 'text/plain' });
  res.end('Not Found');
}

// Start standalone server if run directly
if (require.main === module) {
  const PORT = process.env.PORT || 3003;
  http.createServer(handler).listen(PORT, () => {
    console.log(`777 Asset Server running on port ${PORT}`);
  });
}

module.exports = handler;
