#!/usr/bin/env bash
# Builds build/utanium_<version>_amd64.deb from this folder plus the Electron
# binary in node_modules/electron/dist. Needs: dpkg-deb, node.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

command -v dpkg-deb >/dev/null || { echo "dpkg-deb not found (sudo apt install dpkg-dev)"; exit 1; }
command -v node >/dev/null || { echo "node not found"; exit 1; }

DIST="$ROOT/node_modules/electron/dist"
if [ ! -x "$DIST/electron" ]; then
  echo "Electron binary not found at $DIST/electron"
  echo "Run 'npm install --save-dev electron' first (see README if that crashes on your CPU)."
  exit 1
fi
for f in main.js preload.js brainkernel.html package.json; do
  [ -f "$f" ] || { echo "Missing $f in $ROOT"; exit 1; }
done

PKG="utanium"
ARCH="amd64"
VERSION="$(node -p "require('./package.json').version")"
MAINTAINER="${MAINTAINER:-Ssd <ssd@localhost>}"
STAGE="$ROOT/build/${PKG}_${VERSION}_${ARCH}"
OUT="$ROOT/build/${PKG}_${VERSION}_${ARCH}.deb"

echo "==> Staging $PKG $VERSION"
rm -rf "$STAGE"
install -d "$STAGE/DEBIAN" "$STAGE/opt/utanium" "$STAGE/usr/bin" \
  "$STAGE/usr/share/applications" "$STAGE/usr/share/icons/hicolor/scalable/apps"

# Electron runtime
cp -a "$DIST/." "$STAGE/opt/utanium/"

# The app itself: Electron loads resources/app automatically
install -d "$STAGE/opt/utanium/resources/app"
install -m 644 main.js preload.js brainkernel.html package.json "$STAGE/opt/utanium/resources/app/"

# Launcher: falls back to --no-sandbox only if the SUID sandbox helper isn't set up
printf '%s\n' \
  '#!/bin/sh' \
  'if [ ! -u /opt/utanium/chrome-sandbox ]; then set -- --no-sandbox "$@"; fi' \
  'exec /opt/utanium/electron "$@"' > "$STAGE/usr/bin/utanium"
chmod 755 "$STAGE/usr/bin/utanium"

install -m 644 packaging/utanium.desktop "$STAGE/usr/share/applications/utanium.desktop"
install -m 644 packaging/utanium.svg "$STAGE/usr/share/icons/hicolor/scalable/apps/utanium.svg"

# Chromium's sandbox helper must be root-owned + setuid
chmod 4755 "$STAGE/opt/utanium/chrome-sandbox"
find "$STAGE" -type d -exec chmod 755 {} +

INSTALLED_KB="$(du -sk --exclude=DEBIAN "$STAGE" | cut -f1)"
cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VERSION
Section: utils
Priority: optional
Architecture: $ARCH
Maintainer: $MAINTAINER
Installed-Size: $INSTALLED_KB
Depends: libgtk-3-0t64 | libgtk-3-0, libnss3, libxss1, libxtst6, libasound2t64 | libasound2, libgbm1, libdrm2, libatspi2.0-0t64 | libatspi2.0-0, libnotify4, libsecret-1-0, xdg-utils
Description: Utanium - BrainKernel OS desktop with a real Chromium browser
 A browser-based desktop environment (BrainKernel OS) wrapped in Electron,
 so its built-in browser is real Chromium with no frame or CORS limits.
EOF

printf '%s\n' \
  '#!/bin/sh' \
  'set -e' \
  'chmod 4755 /opt/utanium/chrome-sandbox || true' \
  'if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || true; fi' \
  'if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true; fi' \
  'exit 0' > "$STAGE/DEBIAN/postinst"
printf '%s\n' \
  '#!/bin/sh' \
  'set -e' \
  'if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || true; fi' \
  'if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true; fi' \
  'exit 0' > "$STAGE/DEBIAN/postrm"
chmod 755 "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/postrm"

echo "==> Building $OUT"
dpkg-deb --root-owner-group -Zzstd -z6 --build "$STAGE" "$OUT" >/dev/null
ls -lh "$OUT"
echo
echo "Install with:  sudo apt install $OUT"
echo "Run with:      utanium"
