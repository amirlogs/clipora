<div align="center">

<img src="assets/icons/clipora.svg" width="96" alt="Clipora logo">

# Clipora

**A fast, keyboard-driven clipboard manager for Wayland.**  
Search your history, edit entries in a built-in Vim-capable editor, and OCR any part of your screen.

[![CI](https://github.com/amirlogs/clipora/actions/workflows/ci.yml/badge.svg)](https://github.com/amirlogs/clipora/actions)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Wayland](https://img.shields.io/badge/Wayland-Linux-purple.svg)](https://wayland.freedesktop.org/)

[Requirements](#compatibility--requirements) · [Installation](#installation) · [Usage](#usage) · [Troubleshooting](#troubleshooting) · [Contributing](#contributing)

</div>

<br/>

<div align="center">
  <img src="assets/screenshots/clipboard-main.jpg" alt="Clipora Main HUD" width="880" style="border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);" />
</div>

## Why Clipora?

Most clipboard managers only store history. Clipora lets you **find, edit, and reuse** what you copied without leaving the keyboard or switching apps.

## Features

- **Instant search & quick-copy**: fuzzy search across text, URLs, code, and images, with All / Pinned tabs, type filters, and instant **Enter-to-copy** when typing a new snippet with no matches.
- **Two-pane or Tab-switch editor**: edit any entry in place with undo/redo and in-entry search (`Ctrl+F`), switch between full-width list and editor with `Tab`, or hide the editor pane in **Window & Layout**.
- **Customizable window size & live preview**: choose **Compact**, **Default**, or **Large** presets or dial in exact width (`440–1400 px`) and height (`340–1000 px`) while previewing the real Clipora window live.
- **Optional Vim mode**: motions, operators (`ciw`, `di(`, `dd`), visual modes, and `/` search.
- **Universal Screen OCR**: select a screen region and extract text offline across 100+ languages via `tesseract` + `grim` (supports `--langs auto` for all installed language packs).
- **Privacy-aware**: ignores password-manager clipboard flags. Retention limits and automatic pruning.
- **7 themes (OLED default)**: OLED Black, Dark Slate, Clean Light, Catppuccin Mocha, Nord Frost, Dracula, Auto.
- **Scriptable CLI**: `clipora toggle`, `clipora ocr`, and more.

---

## Compatibility & Requirements

### Supported Compositors

| Status | Compositor | Notes |
|--------|------------|-------|
| **Tested** | COSMIC (`cosmic-comp`) on Fedora | Full support for overlay, auto-paste, and shortcuts |
| **Supported** | GNOME / Mutter (45–48) on Ubuntu, Kali, Debian, Fedora, Arch | Uses GNOME Shell DBus bridge + PyQt6 QML host for the full UI, Vim editor, auto-paste, and OCR |
| **Community / Untested** | Sway, Hyprland, Wayfire, River | Requires `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1` |

### Dependencies

- **Required**:
  - `quickshell` (Wayland layer-shell UI runtime)
  - `wl-clipboard` (`wl-paste` and `wl-copy`)
  - `jq` (JSON processing)
- **Optional**:
  - `wtype` (simulated keystrokes for auto-pasting on Enter; if missing, text is copied to clipboard for manual paste)
  - `tesseract` + `tesseract-langpack-eng`, `grim`, `slurp` (screen-region OCR text extraction)
  - `xdg-utils` (open images or URLs in external default applications)

---

## Installation

### Option A: Ubuntu / Kali Linux / Debian (GNOME 45–48 via `apt`)

1. **Install Qt6 QML dependencies via `apt`**:
   ```bash
   sudo apt-get update && sudo apt-get install -y \
     python3-pyqt6 python3-pyqt6.qtquick \
     qml6-module-qtquick qml6-module-qtquick-controls \
     qml6-module-qtquick-layouts qml6-module-qtquick-window \
     qml6-module-qtquick-shapes qml6-module-qtqml-workerscript \
     qml6-module-qtqml-models qml6-module-qt-labs-platform
   ```
   Optional offline Screen OCR:
   ```bash
   sudo apt-get install -y tesseract-ocr tesseract-ocr-eng
   ```

2. **Install Clipora**:
   ```bash
   git clone -b feat/gnome-extension https://github.com/amirlogs/clipora.git
   cd clipora
   ./scripts/install.sh
   ```
   The installer auto-detects GNOME, installs the GNOME Shell bridge extension, installs the full QML UI + desktop launcher + icons + autostart daemon, and starts Clipora in the background.

3. **Activate the GNOME Shell extension**:
   - **Log out and log back in** (GNOME Shell on Wayland only discovers new/updated extensions on session startup).
   - Enable and verify:
     ```bash
     gnome-extensions enable clipora@amirlogs.github.io
     gnome-extensions info clipora@amirlogs.github.io
     ```
   - Press `Super+V` (or open **Clipora** from the GNOME App Launcher / top bar indicator).
   - **Kali Linux / stock GNOME note**: Stock GNOME binds `Super+V` to the Notification List (`toggle-message-tray`). Open `gnome-extensions prefs clipora@amirlogs.github.io` to either move Notifications to `Super+M` or rebind Clipora to `Alt+V` in one click.

---

### Option B: Fedora + COSMIC Desktop (Quickshell)

### 1. Install Dependencies

Install base dependencies:
```bash
sudo dnf install -y wl-clipboard wtype jq tesseract tesseract-langpack-eng grim slurp
```

Install Quickshell (available in Fedora 41+ repos or via Copr):
```bash
sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

---

### 2. Install Clipora

#### Release Installer (Recommended)

```bash
curl -fsSL https://github.com/amirlogs/clipora/releases/download/v0.1.0/install.sh | bash
```

Pass `--with-shortcut` to automatically bind `Super+V` on COSMIC, and `--with-ocr` (or `--skip-ocr`) to control optional Tesseract OCR installation:
```bash
curl -fsSL https://github.com/amirlogs/clipora/releases/download/v0.1.0/install.sh | bash -s -- --with-shortcut
```

#### From Git Source

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```

This links `clipora` to `~/.local/bin/clipora`, installs the desktop & autostart entries, and starts the background daemon. Make sure `~/.local/bin` is in your `PATH`.

---

### 3. First Run & Autostart

Start the background daemon:
```bash
clipora --daemon &
```

Test opening the overlay:
```bash
clipora toggle
```

Clipora automatically installs an autostart desktop entry at `~/.config/autostart/clipora.desktop` so the background daemon starts automatically upon login.

---

### Uninstall

Run the uninstall script:
```bash
./scripts/uninstall.sh
```

Or remove manually:
```bash
clipora kill
rm -rf ~/.local/share/clipora ~/.local/bin/clipora ~/.local/share/applications/clipora.desktop ~/.config/autostart/clipora.desktop
```

---

## Usage

Copy text, links, or images as usual, then press `Super+V` to open Clipora.

| Key | Action |
|-----|--------|
| `Super+V` | Open / close overlay |
| `↑` `↓` | Move through entries |
| `Enter` | Paste selected entry (or copy & save typed search query when no matches) |
| `Shift+Enter` | Copy without pasting |
| `Ctrl+P` | Pin / unpin selected entry |
| `Delete` | Delete entry (with undo toast) |
| `Tab` | Switch between list and editor pane |
| `Super+Shift+S` | Screen OCR region capture |
| `F1` or `?` | In-app shortcut cheat sheet |

Full reference documentation:
- **[docs/keyboard-shortcuts.md](docs/keyboard-shortcuts.md)**: complete navigation and shortcut list
- **[docs/vim-mode.md](docs/vim-mode.md)**: Vim motions, operators, and search guide
- **[docs/themes.md](docs/themes.md)**: theme palettes, accent tints, and transparency options

---

### Keybinding Setup

#### Automatic Shortcut Configuration
Clipora can automatically detect your desktop and configure your shortcut:
```bash
clipora install-shortcut
```

#### Manual Configuration

**Sway** (`~/.config/sway/config`):
```
bindsym $mod+v exec clipora toggle
bindsym $mod+Shift+s exec clipora ocr
```

**Hyprland** (`~/.config/hypr/hyprland.conf`):
```
bind = SUPER, V, exec, clipora toggle
bind = SUPER SHIFT, S, exec, clipora ocr
```

---

### CLI Reference

| Command | Action |
|---|---|
| `clipora toggle` | Open if closed, close if open |
| `clipora open` | Open explicitly |
| `clipora close` | Close explicitly |
| `clipora status` | Output daemon state (`opened` or `closed`) |
| `clipora ocr` | Trigger screen OCR directly |
| `clipora settings` | Open visual settings window |
| `clipora install-shortcut` | Configure desktop shortcut |
| `clipora --daemon` | Run in foreground (for debugging) |
| `clipora kill` | Stop daemon and background watchers |

---

## Configuration & Privacy

- **Settings**: Press `Ctrl+,` inside Clipora or run `clipora settings`. Use **Window & Layout** to adjust overlay dimensions (`440–1400 × 340–1000 px`) or toggle the right-side editor pane, and use the **Reset** button on any category page (or **Reset to Defaults**) to restore defaults.
- **History Storage**: All history is stored locally at `~/.local/state/clipora/clipboard-history.json` as plaintext JSON. Copied images are cached under `~/.local/state/clipora/images/`.
- **Password Manager Protection**: Clipboard entries flagged with `x-kde-passwordManagerHint` (Bitwarden, 1Password, KeePassXC) are automatically ignored and never saved to disk.
- **Retention Limits**: Set maximum entries (100 to 1000 or unlimited) and age-based cleanup in Settings. Pinned items are protected from pruning.
- **Local OCR**: OCR runs 100% locally via `tesseract` (universal offline OCR supporting 100+ languages via `tesseract-langpack-*` and `--langs auto`). No network requests are made.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `exec: quickshell: not found` | On COSMIC/Sway/Hyprland, `quickshell` is required (Copr on Fedora, AUR on Arch, or Nix). On GNOME, run `./scripts/install.sh --frontend=gnome`. |
| `clipora: command not found` | Ensure `~/.local/bin` is in your `PATH` by adding `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc` or `~/.zshrc`. |
| `Super+V` does nothing | On COSMIC/Sway/Hyprland, run `clipora install-shortcut`. On GNOME, log out and back in after install, verify `gnome-extensions info clipora@amirlogs.github.io`, and check `gnome-extensions prefs clipora@amirlogs.github.io` for a `Super+V` notification-tray conflict. |
| `Enter` doesn't paste into window | Your compositor may lack virtual keyboard support or `wtype` is missing. Press `Shift+Enter` then paste with `Ctrl+V`. |
| OCR returns no text | Check that `tesseract`, `tesseract-langpack-eng`, `grim`, and `slurp` are installed. |
| Daemon fails to start | Run `clipora --daemon` in your terminal to see real-time error logs and missing dependencies. |

---

## How It Works

```
COSMIC / Sway / Hyprland:
  wl-paste watcher ──▶ local history store ──▶ Quickshell UI (QML)

GNOME (Ubuntu / Kali / Fedora / Arch):
  GNOME Shell bridge (extension.js) ──▶ local history store ──▶ PyQt6 QML Host (original QML UI)
         ▲                                                               │
         └──────────────── DBus (Super+V, Paste, OCR Capture) ───────────┘
```

Clipora uses lightweight native `wl-paste` watchers that record clipboard offers to the local JSON store without polling or background UI overhead. When invoked via global shortcut or CLI, Quickshell displays a high-performance Wayland layer-shell overlay centered on your active display.

---

## Development & Testing

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
make test
```

Unit tests cover history normalization, LRU deduplication, editor undo stacks, modal Vim operators, settings validation, and shortcut conflict detection.

---

## Contributing

Contributions and bug reports are welcome! Please open an issue to discuss proposed changes. See [CONTRIBUTING.md](CONTRIBUTING.md).

---

## License

Distributed under the [MIT License](LICENSE).  
Copyright © 2026 Amir Ali and Clipora contributors.
