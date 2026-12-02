/**
 * 777 Asset Page - Automatic APK Sync Utility
 * 
 * Synchronizes release APK builds from Flutter project outputs into 777AssetPage/download/
 * Supports:
 *  - 777 Seller App (777seller)
 *  - 777 Partner App (777partner)
 *  - Future Apps (e.g. Leo / Crypto Auditor)
 */

const fs = require('fs');
const path = require('path');

const ROOT_DIR = path.join(__dirname, '..');
const ASSET_DOWNLOAD_DIR = path.join(__dirname, 'download');

const APKS = [
  {
    name: 'Seller App',
    sourceCandidates: [
      path.join(ROOT_DIR, '777seller', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(ROOT_DIR, '777landingpage', 'download', 'seller-app.apk')
    ],
    destName: 'seller-app.apk',
    downloadFileName: '777_Seller_App.apk'
  },
  {
    name: 'Partner App',
    sourceCandidates: [
      path.join(ROOT_DIR, '777partner', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(ROOT_DIR, '777landingpage', 'download', 'partner-app.apk')
    ],
    destName: 'partner-app.apk',
    downloadFileName: '777_Partner_App.apk'
  },
  {
    name: 'Crypto Auditor',
    sourceCandidates: [
      path.join(ROOT_DIR, '777Auditor', 'auditor_mobile', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(ROOT_DIR, '777landingpage', 'download', 'crypto-auditor.apk')
    ],
    destName: 'crypto-auditor.apk',
    downloadFileName: '777_Crypto_Auditor.apk'
  },
  {
    name: '777 Messenger',
    sourceCandidates: [
      path.join(ROOT_DIR, '777 Messanger', 'messenger_mobile', 'build', 'app', 'outputs', 'flutter-apk', 'app-release.apk'),
      path.join(ROOT_DIR, '777landingpage', 'download', 'messenger-app.apk')
    ],
    destName: 'messenger-app.apk',
    downloadFileName: '777_Messenger_App.apk'
  }
];

function syncApks() {
  if (!fs.existsSync(ASSET_DOWNLOAD_DIR)) {
    fs.mkdirSync(ASSET_DOWNLOAD_DIR, { recursive: true });
  }

  let syncedCount = 0;

  for (const item of APKS) {
    const destPath = path.join(ASSET_DOWNLOAD_DIR, item.destName);
    let bestSource = null;
    let bestMtime = 0;

    for (const src of item.sourceCandidates) {
      if (fs.existsSync(src)) {
        const stat = fs.statSync(src);
        if (stat.size > 1024 * 1024) { // Valid APK size > 1MB
          if (stat.mtimeMs > bestMtime) {
            bestMtime = stat.mtimeMs;
            bestSource = src;
          }
        }
      }
    }

    if (!bestSource) {
      if (!item.optional) {
        if (!fs.existsSync(destPath)) {
          console.warn(`[APK Sync] ⚠️ No source build found for ${item.name} and destination does not exist!`);
        } else {
          const destStat = fs.statSync(destPath);
          console.log(`[APK Sync] ℹ️ Using existing ${item.name} in download/ (${(destStat.size / (1024 * 1024)).toFixed(1)} MB)`);
        }
      }
      continue;
    }

    let shouldCopy = false;
    if (!fs.existsSync(destPath)) {
      shouldCopy = true;
    } else {
      const destStat = fs.statSync(destPath);
      if (bestMtime > destStat.mtimeMs + 2000) { // Source is at least 2s newer
        shouldCopy = true;
      }
    }

    if (shouldCopy) {
      console.log(`[APK Sync] 🔄 Updating ${item.name} from: ${bestSource}`);
      fs.copyFileSync(bestSource, destPath);
      const newStat = fs.statSync(destPath);
      console.log(`[APK Sync] ✅ Updated ${item.name} -> ${(newStat.size / (1024 * 1024)).toFixed(1)} MB`);
      syncedCount++;
    } else {
      const destStat = fs.statSync(destPath);
      console.log(`[APK Sync] ⚡ ${item.name} is up to date: ${(destStat.size / (1024 * 1024)).toFixed(1)} MB`);
    }
  }

  return syncedCount;
}

if (require.main === module) {
  syncApks();
}

module.exports = { syncApks };
