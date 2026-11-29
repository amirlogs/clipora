# Clipora GNOME Shell Extension

Clipora provides a native GNOME Shell extension frontend for GNOME 46 (Ubuntu 24.04).

Because GNOME's compositor (Mutter) does not support the `zwlr_layer_shell_v1` or Wayland data-control protocols required by the Quickshell standalone overlay, the GNOME Shell extension captures clipboard events directly from inside the shell process and renders an integrated panel menu and popup.

---

## Installation

### Automatic Detection via Installer
When you run the standard installer on Ubuntu / GNOME:
```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```
It automatically detects GNOME and installs the extension to:
`~/.local/share/gnome-shell/extensions/clipora@amirlogs.github.io/`

You can also force GNOME extension installation on any system with:
```bash
./scripts/install.sh --frontend=gnome
```

### Activating the Extension
1. **Save your work.**
2. **Log out and log back in** (GNOME Shell on Wayland only detects new extensions during session startup; running `gnome-extensions enable` before logging out will fail).
3. Enable the extension:
   ```bash
   gnome-extensions enable clipora@amirlogs.github.io
   ```
4. Verify the extension is loaded:
   ```bash
   gnome-extensions info clipora@amirlogs.github.io
   ```
5. Press <kbd>Super+V</kbd> to open the clipboard popup!

To open extension settings:
```bash
gnome-extensions prefs clipora@amirlogs.github.io
```

---

## Features & Usage

- **Global Shortcut**: Press <kbd>Super+V</kbd> to toggle the popup.
- **Top Panel Indicator**: Click the clipboard icon in the top panel status area.
- **Search**: Start typing to immediately filter your history.
- **Select & Copy**: Click any entry or navigate with <kbd>↑</kbd> / <kbd>↓</kbd> and press <kbd>Enter</kbd> to copy it to the clipboard.
- **Pin / Unpin**: Press <kbd>P</kbd> while hovering/selecting an entry to pin it. Pinned entries are never auto-pruned.
- **Delete**: Press <kbd>Delete</kbd> on any entry to remove it.
- **Dismiss**: Press <kbd>Esc</kbd> to close.

---

## Known Limits in GNOME v1

The GNOME Shell extension is designed as a lightweight native clipboard capture and search frontend. The following features from the Quickshell frontend are not present in the GNOME extension:
- **No in-place two-pane text editor / Vim mode**: Selecting an item copies it directly to your clipboard for pasting into your target application.
- **No Screen OCR**: OCR remains available via CLI (`clipora ocr`) if `tesseract` and `grim` are installed.
- **No custom theme palettes**: The extension automatically inherits your native GNOME Shell Adwaita styling.

---

## Troubleshooting

### Extension does not appear in Extensions app
Make sure you logged out and back in. GNOME Shell only scans for new extension directories on startup.

### Check Extension Logs
To view Clipora's extension logs in real time:
```bash
journalctl -f -o cat /usr/bin/gnome-shell | grep '\[Clipora\]'
```

### Manual Build / Pack
To compile the schemas and test locally:
```bash
./scripts/build-gnome-extension.sh
gnome-extensions pack gnome-extension/clipora@amirlogs.github.io --force
gnome-extensions install --force clipora@amirlogs.github.io.shell-extension.zip
```
