#!/usr/bin/env bash
set -euo pipefail

echo "==> Uninstalling Clipora..."

# Stop daemon
clipora kill >/dev/null 2>&1 || true

# Remove binaries, release directory, and desktop entries
rm -f "$HOME/.local/bin/clipora"
rm -f "$HOME/.local/share/applications/clipora.desktop"
rm -f "$HOME/.config/autostart/clipora.desktop"
rm -rf "$HOME/.local/share/clipora"
rm -rf "$HOME/.local/share/gnome-shell/extensions/clipora@amirlogs.github.io"
if command -v gnome-extensions >/dev/null 2>&1; then
  gnome-extensions disable clipora@amirlogs.github.io 2>/dev/null || true
fi
find "$HOME/.local/share/icons/hicolor" -name "clipora.*" -delete 2>/dev/null || true
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
fi

echo "==> Removed binary, release files, desktop launcher, and autostart entries."
echo "Note: Your clipboard history in ~/.local/state/clipora/ and config in ~/.config/clipora/ were preserved."
