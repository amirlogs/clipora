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
- **Two-pane editor (toggleable)**: edit any entry in place with undo/redo and in-entry search (`Ctrl+F`), or hide the right-side pane in **Window & Layout** for a compact single-column list.
- **Customizable window size**: choose **Compact**, **Default**, or **Large** presets or dial in exact width (`440–1400 px`) and height (`340–1000 px`).
- **Optional Vim mode**: motions, operators (`ciw`, `di(`, `dd`), visual modes, and `/` search.
- **Screen OCR**: select a screen region and the text goes straight to your clipboard (local `tesseract` + `grim`).
- **Privacy-aware**: ignores password-manager clipboard flags. Retention limits and automatic pruning.
- **7 themes**: Dark Slate, Clean Light, OLED Black, Catppuccin Mocha, Nord Frost, Dracula, Auto.
- **Scriptable CLI**: `clipora toggle`, `clipora ocr`, and more.

---

## Compatibility & Requirements

### Supported Compositors

| Status | Compositor | Notes |
|--------|------------|-------|
| **Tested** | COSMIC (`cosmic-comp`) | Full support for overlay, auto-paste, and shortcuts |
| **Tested** | Sway | Full support (`bindsym` configuration) |
| **Tested** | Hyprland | Full support (`bind` configuration) |
| **Should work** | Wayfire, River, KDE Plasma Wayland | Works with `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1` |
| **Not supported** | GNOME / Mutter | Mutter lacks layer-shell and virtual-keyboard protocols by default |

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

### 1. Install Dependencies

#### Fedora 40 / 41 / 42

Install base dependencies:
```bash
sudo dnf install -y wl-clipboard wtype jq tesseract tesseract-langpack-eng grim slurp
```

Install Quickshell (available in Fedora 41+ repos or via Copr):
```bash
sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

#### Arch Linux / Manjaro

Install base dependencies:
```bash
sudo pacman -S --needed wl-clipboard wtype jq tesseract tesseract-data-eng grim slurp
```

Install Quickshell via AUR:
```bash
paru -S quickshell-git
```

#### Ubuntu 24.04 / Debian 12

Install base dependencies:
```bash
sudo apt update && sudo apt install -y wl-clipboard wtype jq tesseract-ocr tesseract-ocr-eng grim slurp
```

> **Important Note for Ubuntu 24.04:**  
> Quickshell is not packaged in Ubuntu 24.04's default apt repositories, and Ubuntu 24.04 ships Qt 6.4.2 (Quickshell requires Qt 6.6+).  
> To run Clipora on Ubuntu, either run it inside a Fedora/Arch container via **Distrobox**:
> ```bash
> distrobox create --name clipora-box --image registry.fedoraproject.org/fedora:41
> distrobox enter clipora-box
> ```
> Or install Quickshell using [Nix package manager](https://quickshell.outfoxxed.me/docs/getting-started/installing/).

---

### 2. Install Clipora

#### One-Line Installer (Recommended)

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

On COSMIC, pass `--with-shortcut` to automatically bind `Super+V`:
```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash -s -- --with-shortcut
```

#### From Git Source

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```

This installs Clipora to `~/.local/share/clipora` and creates a symlink at `~/.local/bin/clipora`.  
Make sure `~/.local/bin` is in your `PATH`.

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
- **Local OCR**: OCR runs 100% locally on your machine via `tesseract`. No network requests are made.

---

## Troubleshooting

| Problem | Fix |
|---|---|
| `exec: quickshell: not found` | `quickshell` is required. Install it via your package manager (Copr on Fedora, AUR on Arch, or Nix). |
| `clipora: command not found` | Ensure `~/.local/bin` is in your `PATH` by adding `export PATH="$HOME/.local/bin:$PATH"` to `~/.bashrc` or `~/.zshrc`. |
| `Super+V` does nothing | Bind `clipora toggle` in your desktop settings or run `clipora install-shortcut`. |
| `Enter` doesn't paste into window | Your compositor may lack virtual keyboard support or `wtype` is missing. Press `Shift+Enter` then paste with `Ctrl+V`. |
| OCR returns no text | Check that `tesseract`, `tesseract-langpack-eng`, `grim`, and `slurp` are installed. |
| Daemon fails to start | Run `clipora --daemon` in your terminal to see real-time error logs and missing dependencies. |

---

## How It Works

```
wl-paste watcher ──▶ local history store ──▶ Quickshell UI (QML)
                            ▲
                            │
              clipora CLI (toggle, ocr, ...)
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
