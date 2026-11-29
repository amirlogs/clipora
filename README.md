<div align="center">

<img src="assets/icons/clipora.svg" width="96" alt="Clipora logo">

# Clipora

**A fast, keyboard-driven clipboard manager for Wayland.**  
Search your history, edit entries in a built-in Vim-capable editor, and OCR any part of your screen.

[![CI](https://github.com/amirlogs/clipora/actions/workflows/ci.yml/badge.svg)](https://github.com/amirlogs/clipora/actions)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Wayland](https://img.shields.io/badge/Wayland-Linux-purple.svg)](https://wayland.freedesktop.org/)

[Requirements](#compatibility--requirements) · [Installation](#installation) · [GNOME Guide](docs/installation-gnome.md) · [Usage](#usage) · [Troubleshooting](docs/troubleshooting.md) · [Contributing](#contributing)

</div>

<br/>

<div align="center">
  <img src="assets/screenshots/clipboard-main.jpg" alt="Clipora Main HUD" width="880" style="border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);" />
</div>

## Why Clipora?

Most clipboard managers only store history. Clipora lets you **find, edit, and reuse** what you copied without leaving the keyboard or switching apps.

## Features

- **Instant search**: fuzzy search across text, URLs, code, and images, with All / Pinned tabs and type filters.
- **Two-pane editor**: edit any entry in place, with undo/redo and in-entry search (`Ctrl+F`).
- **Optional Vim mode**: motions, operators (`ciw`, `di(`, `dd`), visual modes, and `/` search.
- **Screen OCR**: select a screen region and the text goes straight to your clipboard (local `tesseract` + `grim`).
- **Privacy-aware**: ignores password-manager clipboard flags. Retention limits and automatic pruning.
- **7 themes**: Dark Slate, Clean Light, OLED Black, Catppuccin Mocha, Nord Frost, Dracula, Auto.
- **Scriptable CLI**: `clipora toggle`, `clipora ocr`, and more.

---

## Compatibility & Requirements

### Supported Compositors & Desktops

Clipora provides two frontends depending on your desktop environment:
- **GNOME Shell Extension Frontend**: Built specifically for GNOME 46 (Ubuntu 24.04). It runs natively inside the shell process, captures clipboard offers directly, and does not require Quickshell or layer-shell protocols. See [docs/gnome.md](docs/gnome.md).
- **Quickshell Overlay Frontend**: Built for Wayland compositors that implement `zwlr_layer_shell_v1` (COSMIC, Sway, Hyprland, etc.).

| Status | Desktop / Compositor | Frontend | Notes |
|--------|----------------------|----------|-------|
| **Tested** | GNOME 46 (Ubuntu 24.04) | GNOME Extension | Full support via native shell extension |
| **Tested** | COSMIC (`cosmic-comp`) | Quickshell | Full support for overlay, auto-paste, and shortcuts |
| **Tested** | Sway | Quickshell | Full support (`bindsym` configuration) |
| **Tested** | Hyprland | Quickshell | Full support (`bind` configuration) |
| **Should work** | Wayfire, River, KDE Plasma Wayland | Quickshell | Works with `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1` |

### Dependencies

#### For GNOME 46 (Ubuntu 24.04)
- **Required**:
  - `gnome-shell` (46)
  - `jq` (JSON processing)
- **Optional**:
  - `tesseract-ocr`, `grim`, `slurp` (for CLI screen OCR via `clipora ocr`)

*(Note: Quickshell, wl-clipboard, and wtype are not required when running on GNOME).*

#### For Quickshell Frontend (COSMIC, Sway, Hyprland, KDE)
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

> [!TIP]
> **Dedicated Installation Guides:**
> - 🐧 **[GNOME Installation Guide (Ubuntu 24.04)](docs/installation-gnome.md)**
> - 🚀 **[Quickshell Installation Guide (COSMIC, Sway, Hyprland)](docs/installation-quickshell.md)**
> - 📦 **[Dependencies Matrix](docs/dependencies.md)** · 🧭 **[Getting Started](docs/getting-started.md)** · 🛠️ **[Troubleshooting Guide](docs/troubleshooting.md)**

### 1. Install Dependencies

#### Ubuntu 24.04 (GNOME 46)

Clipora runs natively on Ubuntu 24.04 as a GNOME Shell extension without requiring Quickshell.

Install base dependency:
```bash
sudo apt update && sudo apt install -y jq
```

*(Optional, for OCR support via CLI)*:
```bash
sudo apt install -y tesseract-ocr tesseract-ocr-eng grim slurp
```

#### Fedora 40 / 41 / 42 (COSMIC / Sway / Hyprland)

Install base dependencies:
```bash
sudo dnf install -y wl-clipboard wtype jq tesseract tesseract-langpack-eng grim slurp
```

Install Quickshell (available in Fedora 41+ repos or via Copr):
```bash
sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

#### Arch Linux / Manjaro (COSMIC / Sway / Hyprland)

Install base dependencies:
```bash
sudo pacman -S --needed wl-clipboard wtype jq tesseract tesseract-data-eng grim slurp
```

Install Quickshell via AUR:
```bash
paru -S quickshell-git
```

---

### 2. Install Clipora

The installer automatically detects your desktop environment and installs the corresponding frontend (`gnome` on GNOME/Ubuntu, `quickshell` on COSMIC/Sway/Hyprland):

#### One-Line Installer (Recommended)

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

On COSMIC, pass `--with-shortcut` to automatically bind `Super+V`:
```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash -s -- --with-shortcut
```

You can also explicitly force a frontend with `--frontend=gnome` or `--frontend=quickshell`:
```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash -s -- --frontend=gnome
```

#### From Git Source

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```

---

### 3. First Run & Activation

#### On Ubuntu 24.04 / GNOME:
1. **Save your work.**
2. **Log out and log back in** (GNOME Shell on Wayland only detects new extensions during session startup; running `gnome-extensions enable` before logging out will report that the extension does not exist).
3. Enable the extension:
   ```bash
   gnome-extensions enable clipora@amirlogs.github.io
   ```
4. Verify the extension is loaded:
   ```bash
   gnome-extensions info clipora@amirlogs.github.io
   ```
5. Press `Super+V` to open the popup, or click the clipboard icon in the top panel.
6. See **[docs/installation-gnome.md](docs/installation-gnome.md)** and **[docs/gnome.md](docs/gnome.md)** for preferences and details.

#### On COSMIC, Sway, or Hyprland:
1. Start the background daemon:
   ```bash
   clipora --daemon &
   ```
2. Test opening the overlay:
   ```bash
   clipora toggle
   ```
   *(Clipora automatically installs an autostart desktop entry at `~/.config/autostart/clipora.desktop` so the background daemon starts automatically upon login).*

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
| `Enter` | Paste selected entry |
| `Shift+Enter` | Copy without pasting |
| `Ctrl+P` | Pin / unpin selected entry |
| `Delete` | Delete entry (with undo toast) |
| `Tab` | Switch between list and editor pane |
| `Super+Shift+S` | Screen OCR region capture |
| `F1` or `?` | In-app shortcut cheat sheet |

Full reference documentation:
- **[docs/gnome.md](docs/gnome.md)**: GNOME Shell extension setup, features, and preferences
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
|---------|--------|
| `clipora toggle` | Open if closed, close if open (Quickshell frontend) |
| `clipora open` | Open overlay explicitly |
| `clipora close` | Close overlay explicitly |
| `clipora status` | Output daemon state (`opened` or `closed`) |
| `clipora ocr` | Trigger screen OCR directly |
| `clipora settings` | Open visual settings window |
| `clipora install-shortcut` | Configure desktop shortcut |
| `clipora --daemon` | Run background daemon in foreground (for debugging) |
| `clipora kill` | Stop daemon and background watchers |

---

## Configuration & Privacy

- **Settings**: Press `Ctrl+,` inside Clipora or run `clipora settings`. On GNOME, open extension settings via `gnome-extensions prefs clipora@amirlogs.github.io`.
- **History Storage**: All history is stored locally at `~/.local/state/clipora/clipboard-history.json` as plaintext JSON. Copied images are cached under `~/.local/state/clipora/images/`.
- **Password Manager Protection**: Clipboard entries flagged with `x-kde-passwordManagerHint` (Bitwarden, 1Password, KeePassXC) are automatically ignored and never saved to disk.
- **Retention Limits**: Set maximum entries (100 to 1000 or unlimited) and age-based cleanup in Settings. Pinned items are protected from pruning.
- **Local OCR**: OCR runs 100% locally on your machine via `tesseract`. No network requests are made.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `GNOME extension not visible in Extensions app` | Log out and log back in (GNOME Shell only indexes new extensions at session startup). |
| `exec: quickshell: not found` | If running on GNOME, reinstall with `./scripts/install.sh --frontend=gnome` (Quickshell is not used on GNOME). On COSMIC/Sway/Hyprland, install Quickshell via Copr or AUR. |
| `clipora: command not found` | Ensure `~/.local/bin` is in your `PATH` by adding `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc` or `~/.zshrc`. |
| `Super+V` does nothing | On GNOME, verify the extension is enabled with `gnome-extensions enable clipora@amirlogs.github.io`. On COSMIC/Sway/Hyprland, run `clipora install-shortcut`. |
| `Enter` doesn't paste into window | On Wayland compositors lacking virtual keyboard support, or if `wtype` is missing, press `Shift+Enter` (or `Enter` in GNOME) to copy, then paste with `Ctrl+V`. |
| OCR returns no text | Check that `tesseract`, `tesseract-langpack-eng`, `grim`, and `slurp` are installed. |
| Daemon fails to start | Run `clipora --daemon` in your terminal to see real-time error logs and missing dependencies. |
| Check GNOME extension logs | Run `journalctl -f -o cat /usr/bin/gnome-shell \| grep '\[Clipora\]'` to inspect extension events in real time. |

---

## How It Works

Clipora provides two architectures tailored to Wayland compositor capabilities:

### GNOME 46 (Ubuntu 24.04)
Runs directly inside the GNOME Shell process as an extension, capturing clipboard updates without external daemons:
```
Meta.Selection (owner-changed) ──▶ ~/.local/state/clipora/ ──▶ Shell Panel & Popup UI
                                          ▲
                                          │
                              clipora CLI (settings, ocr)
```

### COSMIC, Sway, Hyprland (Quickshell Overlay)
Uses native Wayland protocols (`zwlr_layer_shell_v1`) to present a fast desktop HUD:
```
wl-paste --watch ──▶ ~/.local/state/clipora/ ──▶ Quickshell Overlay (QML)
                             ▲
                             │
                clipora CLI (toggle, ocr)
```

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
