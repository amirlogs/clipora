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

echo "==> Removed binary, release files, desktop launcher, and autostart entries."
echo "Note: Your clipboard history in ~/.local/state/clipora/ and config in ~/.config/clipora/ were preserved."
