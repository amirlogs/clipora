#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
VERSION="0.1.0"
PKG_DIR="$(mktemp -d)/clipora_${VERSION}_all"
trap 'rm -rf "$(dirname "$PKG_DIR")"' EXIT

echo "==> Building Debian package for Clipora $VERSION..."
mkdir -p "$PKG_DIR/DEBIAN"
cp "$SCRIPT_DIR/packaging/debian/control" "$PKG_DIR/DEBIAN/control"

make -C "$SCRIPT_DIR" install DESTDIR="$PKG_DIR" PREFIX="/usr"

mkdir -p "$SCRIPT_DIR/dist"
dpkg-deb --build --root-owner-group "$PKG_DIR" "$SCRIPT_DIR/dist/clipora_${VERSION}_all.deb"
echo "==> Successfully built: dist/clipora_${VERSION}_all.deb"
