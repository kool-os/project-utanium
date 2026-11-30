#!/usr/bin/env bash
# Builds build/rpm/x86_64/utanium-<version>-1.<fedora>.x86_64.rpm from
# packaging/build-deb.sh's Electron runtime layout and the app files.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT="$PWD"

command -v rpmbuild >/dev/null || { echo "rpmbuild not found (install rpm-build)"; exit 1; }
command -v python3 >/dev/null || { echo "python3 not found"; exit 1; }

DIST="$ROOT/node_modules/electron/dist"
if [ ! -x "$DIST/electron" ]; then
  echo "Electron binary not found at $DIST/electron"
  echo "Install Electron first (see README)."
  exit 1
fi

VERSION="$(python3 -c 'import json; print(json.load(open("package.json"))["version"])')"
TOPDIR="$ROOT/build/rpmbuild"
SOURCE="$TOPDIR/SOURCES/utanium-$VERSION"
OUT="$ROOT/build/rpm"

rm -rf "$TOPDIR" "$OUT"
install -d "$TOPDIR"/{BUILD,BUILDROOT,RPMS,SOURCES,SPECS,SRPMS} "$SOURCE"/{electron,app} \
  "$SOURCE/share/applications" "$SOURCE/share/icons/hicolor/scalable/apps"
cp -a "$DIST/." "$SOURCE/electron/"
KEEP="${KEEP_LOCALES:-en-US}"
if [ "$KEEP" != "all" ] && [ -d "$SOURCE/electron/locales" ]; then
  for pak in "$SOURCE"/electron/locales/*.pak; do
    [ -e "$pak" ] || continue
    base="$(basename "$pak" .pak)"
    keep=0
    for locale in $KEEP; do [ "$base" = "$locale" ] && keep=1; done
    [ "$keep" = 1 ] || rm -f "$pak"
  done
fi
install -m 644 main.js preload.js brainkernel.html package.json "$SOURCE/app/"
install -m 644 packaging/utanium.desktop "$SOURCE/share/applications/utanium.desktop"
install -m 644 packaging/utanium.svg "$SOURCE/share/icons/hicolor/scalable/apps/utanium.svg"
tar -C "$TOPDIR/SOURCES" -czf "$TOPDIR/SOURCES/utanium-$VERSION.tar.gz" "utanium-$VERSION"
rm -rf "$SOURCE"

cat > "$TOPDIR/SPECS/utanium.spec" <<'SPEC'
%global debug_package %{nil}
%global __debug_install_post %{nil}

Name:           utanium
Version:        %{pkg_version}
Release:        1%{?dist}
Summary:        Utanium BrainKernel OS desktop
License:        LicenseRef-Utanium
URL:            https://github.com/kool-os/project-utanium
Source0:        %{name}-%{version}.tar.gz
BuildArch:      x86_64
Requires:       xdg-utils
Requires:       gtk3
Requires:       nss
Requires:       libXScrnSaver
Requires:       libXtst
Requires:       alsa-lib
Requires:       mesa-libgbm
Requires:       libdrm
Requires:       at-spi2-core
Requires:       libnotify
Requires:       libsecret

%description
A browser-based desktop environment wrapped in Electron with a real Chromium browser.

%prep
%setup -q

%install
rm -rf %{buildroot}
install -d %{buildroot}/opt/utanium/resources/app \
  %{buildroot}/usr/bin \
  %{buildroot}/usr/share/applications \
  %{buildroot}/usr/share/icons/hicolor/scalable/apps
cp -a electron/. %{buildroot}/opt/utanium/
install -m 644 app/main.js app/preload.js app/brainkernel.html app/package.json %{buildroot}/opt/utanium/resources/app/
install -m 755 /dev/null %{buildroot}/usr/bin/utanium
cat > %{buildroot}/usr/bin/utanium <<'LAUNCHER'
#!/bin/sh
if [ ! -u /opt/utanium/chrome-sandbox ]; then set -- --no-sandbox "$@"; fi
exec /opt/utanium/electron "$@"
LAUNCHER
install -m 644 share/applications/utanium.desktop %{buildroot}/usr/share/applications/utanium.desktop
install -m 644 share/icons/hicolor/scalable/apps/utanium.svg %{buildroot}/usr/share/icons/hicolor/scalable/apps/utanium.svg
chmod 4755 %{buildroot}/opt/utanium/chrome-sandbox
find %{buildroot}/opt/utanium -type d -exec chmod 755 {} +

%post
if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || :; fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q -t /usr/share/icons/hicolor || :; fi

%postun
if command -v update-desktop-database >/dev/null 2>&1; then update-desktop-database -q /usr/share/applications || :; fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then gtk-update-icon-cache -q -t /usr/share/icons/hicolor || :; fi

%files
%exclude /opt/utanium/chrome-sandbox
/opt/utanium/*
%attr(4755,root,root) /opt/utanium/chrome-sandbox
/usr/bin/utanium
/usr/share/applications/utanium.desktop
/usr/share/icons/hicolor/scalable/apps/utanium.svg

%changelog
* Mon Nov 30 2026 kool-os-dev <ssd@users.noreply.github.com> - %{version}-1
- Package Utanium for Fedora.
SPEC

rpmbuild -bb --define "_topdir $TOPDIR" --define "_rpmdir $OUT" \
  --define "pkg_version $VERSION" "$TOPDIR/SPECS/utanium.spec"
find "$OUT" -type f -name 'utanium-*.rpm' -print
