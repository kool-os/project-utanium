#!/usr/bin/env bash
# Builds build/utanium_<version>_amd64.deb from this folder plus the Electron
# binary in node_modules/electron/dist. Needs: dpkg-deb, node.
#
# Env (all optional):
#   DEB_COMPRESS   gzip (default) | zstd | xz     (dpkg does not support lz4 in .deb files)
#   DEB_LEVEL      compression level, default 9
#   KEEP_LOCALES   Chromium UI languages to keep, default "en-US"; use "all" to keep every language
#   MAINTAINER     "Name <mail>" for the package control file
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

# Chromium ships ~50 UI languages (tens of MB). Keep only KEEP_LOCALES (default en-US).
KEEP="${KEEP_LOCALES:-en-US}"
if [ "$KEEP" != "all" ] && [ -d "$STAGE/opt/utanium/locales" ]; then
  for pak in "$STAGE"/opt/utanium/locales/*.pak; do
    [ -e "$pak" ] || continue
    base="$(basename "$pak" .pak)"
    keep=0
    for l in $KEEP; do [ "$base" = "$l" ] && keep=1; done
    [ "$keep" = 1 ] || rm -f "$pak"
  done
fi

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

ALGO="${DEB_COMPRESS:-gzip}"
LEVEL="${DEB_LEVEL:-9}"
THREADS=()
if dpkg-deb --help 2>&1 | grep -q -- '--threads-max'; then THREADS=("--threads-max=$(nproc)"); fi
echo "==> Building $OUT ($ALGO level $LEVEL)"
dpkg-deb --root-owner-group -Z"$ALGO" -z"$LEVEL" "${THREADS[@]}" --build "$STAGE" "$OUT" >/dev/null
ls -lh "$OUT"
echo
echo "Install with:  sudo apt install $OUT"
echo "Run with:      utanium"
