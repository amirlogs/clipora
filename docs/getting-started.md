# Getting Started with Clipora

Welcome to Clipora! This guide helps you navigate your first steps after installation.

---

## 1. Verifying Installation

### On GNOME (Ubuntu 24.04):
1. Confirm that the extension is enabled:
   ```bash
   gnome-extensions info clipora@amirlogs.github.io
   ```
2. Look for the clipboard icon in the top panel status bar.
3. Press <kbd>Super+V</kbd> to open the popup menu.

### On COSMIC, Sway, Hyprland:
1. Verify the daemon is active:
   ```bash
   clipora status
   ```
   *(Should return `closed` or `opened`).*
2. Toggle the overlay:
   ```bash
   clipora toggle
   ```

---

## 2. Core Concepts

### Search & Filtering
- As soon as you open Clipora, start typing to filter entries in real time.
- Matches are highlighted automatically.

### Pinning Items
- Pinned items are saved permanently and are exempt from automatic pruning and history limits.
- On GNOME: Press <kbd>P</kbd> while an item is highlighted.
- On Quickshell: Press <kbd>Ctrl+P</kbd> or click the pin icon.

### Deleting Items
- Highlight an item and press <kbd>Delete</kbd>.

---

## 3. History Storage & Privacy

All clipboard history is saved locally on your computer:
- **History File**: `~/.local/state/clipora/clipboard-history.json`
- **Cached Images**: `~/.local/state/clipora/images/`

### Password Manager Protection
Clipora respects clipboard privacy flags (`x-kde-passwordManagerHint` and `application/x-keepassxc-password`). Passwords copied from 1Password, Bitwarden, KeePassXC, and compatible tools are automatically ignored and never saved to disk.

---

## 4. Screen OCR Capture

Extract text from any part of your screen directly to your clipboard:
```bash
clipora ocr
```
Select the region with your mouse. The extracted text is automatically added to your clipboard history and ready to paste.
