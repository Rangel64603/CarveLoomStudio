#!/usr/bin/env bash
# Package an already-built Linux bundle as a portable tar.gz and a Debian package.
#
#   flutter build linux --release
#   scripts/package_linux.sh [output-directory]
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/dist}"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
VERSION="$(sed -n 's/^version: \([^+]*\).*/\1/p' "$ROOT/pubspec.yaml" | head -1)"
APP="carveloom-studio"
ARCHIVE="CarveLoom-Studio-${VERSION}-linux-x86_64"
if [ ! -x "$BUNDLE/carveloom_studio" ]; then
  echo "Build first: flutter build linux --release" >&2
  exit 1
fi
PATCHELF="${PATCHELF:-patchelf}"
if ! command -v "$PATCHELF" >/dev/null 2>&1; then
  echo "patchelf is required to make the Linux bundle relocatable (Ubuntu: sudo apt install patchelf)." >&2
  exit 1
fi

fix_rpaths() {
  local app="$1"
  local lib
  # Flutter's Linux plugins can retain absolute build directories in their
  # RUNPATH. Replace them with $ORIGIN so the shipped bundle finds its own
  # shared libraries wherever it is extracted or installed.
  for lib in libplatform_serial_plugin.so liburl_launcher_linux_plugin.so; do
    if [ -f "$app/lib/$lib" ]; then
      "$PATCHELF" --set-rpath '$ORIGIN' "$app/lib/$lib"
    fi
  done
  "$PATCHELF" --set-rpath '$ORIGIN/lib' "$app/carveloom_studio"
}

mkdir -p "$OUT"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

# Portable tar.gz
mkdir -p "$STAGE/$ARCHIVE"
cp -a "$BUNDLE"/. "$STAGE/$ARCHIVE/"
cp "$ROOT/LICENSE" "$ROOT/README.md" "$ROOT/docs/SAFETY.md" "$ROOT/THIRD_PARTY_NOTICES.md" "$STAGE/$ARCHIVE/"
cp "$ROOT/docs/legal/privacy-policy.md" "$STAGE/$ARCHIVE/"
cp "$ROOT/packaging/linux/carveloom-studio.desktop" "$STAGE/$ARCHIVE/"
cp "$ROOT/assets/branding/app_icon.png" "$STAGE/$ARCHIVE/carveloom-studio.png"
fix_rpaths "$STAGE/$ARCHIVE"
tar -C "$STAGE" -czf "$OUT/$ARCHIVE.tar.gz" "$ARCHIVE"
SHA_TAR="$(sha256sum "$OUT/$ARCHIVE.tar.gz" | awk '{print $1}')"

# Debian package
DEB="$STAGE/deb"
mkdir -p \
  "$DEB/DEBIAN" \
  "$DEB/opt/carveloom-studio" \
  "$DEB/usr/share/applications" \
  "$DEB/usr/share/icons/hicolor/512x512/apps" \
  "$DEB/usr/share/doc/carveloom-studio"
cp -a "$BUNDLE"/. "$DEB/opt/carveloom-studio/"
cp "$ROOT/packaging/linux/carveloom-studio.desktop" "$DEB/usr/share/applications/carveloom-studio.desktop"
cp "$ROOT/assets/branding/app_icon.png" "$DEB/usr/share/icons/hicolor/512x512/apps/carveloom-studio.png"
cp "$ROOT/LICENSE" "$ROOT/README.md" "$ROOT/docs/SAFETY.md" "$ROOT/THIRD_PARTY_NOTICES.md" "$DEB/usr/share/doc/carveloom-studio/"
cp "$ROOT/docs/legal/privacy-policy.md" "$DEB/usr/share/doc/carveloom-studio/"
fix_rpaths "$DEB/opt/carveloom-studio"
cat > "$DEB/DEBIAN/control" <<EOF
Package: carveloom-studio
Version: $VERSION
Section: graphics
Priority: optional
Architecture: amd64
Maintainer: Rangel Strashimirov <Rangel.Strashimirov@gmail.com>
Depends: libgtk-3-0 | libgtk-3-0t64, libstdc++6, libc6, libglib2.0-0 | libglib2.0-0t64
Recommends: bluez
Description: CarveLoom Studio - GRBL laser engraving control and 3D relief studio
 Desktop and local control studio for GRBL laser controllers such as the
 MKS DLC32 V2, with image, text and 3D relief preparation.
Homepage: https://github.com/Rangel64603/carveloom-studio
EOF
chmod 0755 "$DEB/opt/carveloom-studio/carveloom_studio"
dpkg-deb --build --root-owner-group "$DEB" "$OUT/CarveLoom-Studio_${VERSION}_amd64.deb" >/dev/null
SHA_DEB="$(sha256sum "$OUT/CarveLoom-Studio_${VERSION}_amd64.deb" | awk '{print $1}')"
printf '%s  %s\n' "$SHA_TAR" "$ARCHIVE.tar.gz" "$SHA_DEB" "CarveLoom-Studio_${VERSION}_amd64.deb" > "$OUT/SHA256SUMS-linux.txt"
echo "Linux packages written to $OUT"
