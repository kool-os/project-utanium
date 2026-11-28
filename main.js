'use strict';
const { app, BrowserWindow, shell, session, ipcMain } = require('electron');
const path = require('path');
const fs = require('fs');

const WEBVIEW_PARTITION = 'persist:brainkernel-browser';
const DEFAULT_HTML = path.join(__dirname, 'brainkernel.html');

let mainWindow = null;

const isHttpUrl = (u) => /^https?:\/\//i.test(String(u || ''));

// Optional: `npx electron . /path/to/other.html` loads that file instead.
function resolveHtmlPath() {
  const arg = process.argv.slice(1).find((a) => /\.html?$/i.test(a) && fs.existsSync(a));
  return arg ? path.resolve(arg) : DEFAULT_HTML;
}

function setupBrowserSession() {
  const ses = session.fromPartition(WEBVIEW_PARTITION);

  // Many sites sniff "Electron/xx" in the user agent. Look like plain Chrome.
  ses.setUserAgent(ses.getUserAgent().replace(/\s(Electron|brainkernel-os)\/\S+/gi, ''));

  // Safe defaults: allow the harmless stuff, deny camera/mic/location/etc.
  // Add permission names here if you want sites to be able to ask for them.
  const allowed = new Set(['fullscreen', 'clipboard-sanitized-write', 'pointerLock']);
  ses.setPermissionRequestHandler((_wc, permission, callback) => callback(allowed.has(permission)));
  ses.setPermissionCheckHandler((_wc, permission) => allowed.has(permission));
}

function createWindow() {
  mainWindow = new BrowserWindow({
    width: 1440,
    height: 900,
    backgroundColor: '#0a0e14',
    title: 'BrainKernel OS',
    autoHideMenuBar: true,
    webPreferences: {
      preload: path.join(__dirname, 'preload.js'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: true,
      webviewTag: true, // needed for the real Chromium <webview> browser
      spellcheck: false
    }
  });

  const wc = mainWindow.webContents;

  // The BrainKernel page itself never navigates away from the local file.
  wc.on('will-navigate', (event, url) => {
    if (!url.startsWith('file://')) event.preventDefault();
  });

  // window.open() from the OS UI (e.g. the "open in real browser" button).
  wc.setWindowOpenHandler(({ url }) => {
    if (isHttpUrl(url)) shell.openExternal(url);
    return { action: 'deny' };
  });

  // Lock down every <webview> the page tries to create.
  wc.on('will-attach-webview', (event, webPreferences, params) => {
    delete webPreferences.preload;
    delete webPreferences.preloadURL;
    webPreferences.nodeIntegration = false;
    webPreferences.nodeIntegrationInSubFrames = false;
    webPreferences.contextIsolation = true;
    webPreferences.webSecurity = true;
    webPreferences.allowRunningInsecureContent = false;
    params.partition = WEBVIEW_PARTITION;
    const src = params.src || 'about:blank';
    if (!isHttpUrl(src) && src !== 'about:blank') event.preventDefault();
  });

  mainWindow.loadFile(resolveHtmlPath());
  mainWindow.on('closed', () => { mainWindow = null; });
}

// Popups / target=_blank inside a browser tab -> open as a new BrainKernel tab.
app.on('web-contents-created', (_event, contents) => {
  if (contents.getType() === 'webview') {
    contents.setWindowOpenHandler(({ url }) => {
      if (isHttpUrl(url) && mainWindow && !mainWindow.isDestroyed()) {
        mainWindow.webContents.send('bk:open-tab', url);
      }
      return { action: 'deny' };
    });
  }
});

ipcMain.on('bk:open-external', (_event, url) => {
  if (isHttpUrl(url)) shell.openExternal(url);
});

if (!app.requestSingleInstanceLock()) {
  app.quit();
} else {
  app.on('second-instance', () => {
    if (mainWindow) {
      if (mainWindow.isMinimized()) mainWindow.restore();
      mainWindow.focus();
    }
  });
  app.whenReady().then(() => {
    setupBrowserSession();
    createWindow();
    app.on('activate', () => { if (BrowserWindow.getAllWindows().length === 0) createWindow(); });
  });
  app.on('window-all-closed', () => { if (process.platform !== 'darwin') app.quit(); });
}
