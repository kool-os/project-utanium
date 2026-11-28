# Project Utanium

**BrainKernel OS** (a full browser desktop in one HTML file) wrapped in Electron, so its built-in
browser is real Chromium: no iframe blocking, no CORS proxies, real cookies and logins.

- `brainkernel.html` - the desktop itself
- `main.js` / `preload.js` - Electron shell and a small, locked-down bridge
- `packaging/` - `.deb` build script, desktop entry, icon

Opened in a normal browser, `brainkernel.html` still works and falls back to the proxy browser.

## Run from source

Needs Node 22.12+ (Electron requires it).

```bash
npm install --save-dev electron
npm start
```

On Ubuntu 24.04 / Linux Mint 22 the Chromium sandbox is often blocked by AppArmor. Either use
`npm run start:nosandbox`, or make the helper setuid:

```bash
sudo chown root node_modules/electron/dist/chrome-sandbox
sudo chmod 4755 node_modules/electron/dist/chrome-sandbox
```

### CPUs without AVX (e.g. Celeron/Pentium Silver)

npm's Electron installer can crash with `Illegal instruction`. Skip it and fetch the binary by hand:

```bash
V=$(node -p "require('./node_modules/electron/package.json').version")
curl -L -o /tmp/electron.zip "https://github.com/electron/electron/releases/download/v$V/electron-v$V-linux-x64.zip"
mkdir -p node_modules/electron/dist
unzip -oq /tmp/electron.zip -d node_modules/electron/dist
echo -n electron > node_modules/electron/path.txt
```

## Build the .deb

```bash
npm run build:deb
sudo apt install ./build/utanium_*_amd64.deb
utanium
```

Set `MAINTAINER="Your Name <you@example.com>"` before building to change the package maintainer.
Attach the `.deb` to a GitHub Release instead of committing it (it is over 100 MB).

## Notes

- Browser tabs use a separate persistent session; camera, mic and location are denied by default
  (see `main.js` to change that).
- Sites may still refuse sign-in from embedded browsers.

License: not chosen yet.
