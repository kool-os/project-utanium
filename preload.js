'use strict';
// Tiny, safe bridge between BrainKernel (the HTML desktop) and Electron.
// The page can only call the functions listed here.
const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('brainkernelElectron', {
  isElectron: true,
  platform: process.platform,
  versions: {
    electron: process.versions.electron,
    chrome: process.versions.chrome
  },
  // Called when a page in the browser tries to open a popup / target=_blank link.
  onOpenTab(callback) {
    const listener = (_event, url) => callback(url);
    ipcRenderer.on('bk:open-tab', listener);
    return () => ipcRenderer.removeListener('bk:open-tab', listener);
  },
  // Open a link in the system's default browser.
  openExternal(url) {
    ipcRenderer.send('bk:open-external', String(url));
  }
});
