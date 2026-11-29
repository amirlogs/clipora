<div align="center">

<img src="assets/icons/clipora.svg" width="96" alt="Clipora logo">

# Clipora

**A fast, keyboard-driven clipboard manager for Wayland.**  
Search your history, edit entries in a built-in Vim-capable editor, and OCR any part of your screen.

[![CI](https://github.com/amirlogs/clipora/actions/workflows/ci.yml/badge.svg)](https://github.com/amirlogs/clipora/actions)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Wayland](https://img.shields.io/badge/Wayland-Linux-purple.svg)](https://wayland.freedesktop.org/)

[Install](#installation) · [Usage](#usage) · [Shortcuts](#usage) · [Troubleshooting](#troubleshooting) · [Contributing](#contributing)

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

## Installation

### 1. Check compatibility

| Status | Compositors |
|--------|-------------|
| **Tested** | COSMIC (`cosmic-comp`), Sway, Hyprland |
| **Should work** | Wayfire, River, KDE Plasma Wayland, and other wlroots-based compositors |
| **Not supported** | GNOME / Mutter (requires a third-party layer-shell extension) |

Clipora needs the `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1` Wayland protocols.

### 2. Install dependencies

**Fedora (40 / 41 / 42)**
```bash
sudo dnf install -y wl-clipboard wtype jq perl-JSON-PP tesseract tesseract-langpack-eng grim slurp
# quickshell is in official repos on Fedora 41+ or via Copr:
# sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

**Arch / Manjaro**
```bash
sudo pacman -S --needed wl-clipboard wtype jq perl tesseract tesseract-data-eng grim slurp
# quickshell from AUR:
# paru -S quickshell-git   # or yay -S quickshell-git
```

**Ubuntu / Debian**
```bash
sudo apt update && sudo apt install -y wl-clipboard wtype jq libjson-pp-perl tesseract-ocr tesseract-ocr-eng grim slurp
# quickshell build instructions: https://quickshell.outfoxxed.me/docs/getting-started/installing/
```

### 3. Install Clipora

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

Prefer to read the script first?

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
less scripts/install.sh   # review it
./scripts/install.sh
```

This installs to `~/.local/share/clipora` and links the CLI to `~/.local/bin/clipora`.  
Make sure `~/.local/bin` is in your `PATH`.  
On COSMIC, add `--with-shortcut` to register `Super+V` automatically.

### 4. Start it

```bash
clipora --daemon &   # or start on login via ~/.config/autostart/clipora.desktop
clipora toggle       # opens the overlay
```

### Uninstall

```bash
./scripts/uninstall.sh
# or manually:
clipora kill
rm -rf ~/.local/share/clipora ~/.local/bin/clipora ~/.local/share/applications/clipora.desktop ~/.config/autostart/clipora.desktop
```

## Usage

Copy things as usual, then press `Super+V` to open Clipora.

| Key | Action |
|-----|--------|
| `Super+V` | Open / close overlay |
| `↑` `↓` | Move through entries |
| `Enter` | Paste selected entry |
| `Shift+Enter` | Copy without pasting |
| `Ctrl+P` | Pin / unpin |
| `Delete` | Delete (with undo toast) |
| `Tab` | Switch between list and editor |
| `Super+Shift+S` | Screen OCR |
| `F1` or `?` | In-app cheat sheet |

Full reference: **[docs/keyboard-shortcuts.md](docs/keyboard-shortcuts.md)** · **[docs/vim-mode.md](docs/vim-mode.md)**

### Keybinding setup (non-COSMIC)

**Sway** (`~/.config/sway/config`)
```
bindsym $mod+v exec clipora toggle
bindsym $mod+Shift+s exec clipora ocr
```

**Hyprland** (`~/.config/hypr/hyprland.conf`)
```
bind = SUPER, V, exec, clipora toggle
bind = SUPER SHIFT, S, exec, clipora ocr
```

### CLI

```bash
clipora toggle     # open if closed, close if open
clipora open       # open explicitly
clipora close      # close explicitly
clipora status     # prints "opened" or "closed"
clipora ocr        # screen-region OCR to clipboard
clipora settings   # open settings
clipora --daemon   # run in foreground (debugging)
clipora kill       # stop the daemon and watchers
```

## Configuration & Privacy

- Settings: **Settings → General / Editor / Appearance** (`Ctrl+,`).
- History is stored at `~/.local/state/clipora/clipboard-history.json` as human-readable JSON (images in `~/.local/state/clipora/images/`).
- Entries flagged by password managers (`x-kde-passwordManagerHint`) are never saved.
- Retention: 100 to 1000 entries or unlimited. Pinned entries are never pruned.
- OCR runs locally. No data leaves your machine.

Themes and appearance options: [docs/themes.md](docs/themes.md)

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `clipora: command not found` | Add `~/.local/bin` to your `PATH` (`export PATH="$HOME/.local/bin:$PATH"` in `~/.bashrc` or `~/.zshrc`) |
| `Super+V` does nothing | Bind it manually (see Keybinding setup) or run `clipora-shortcuts --open "Super+V"` |
| Enter doesn't paste | Your compositor may lack virtual-keyboard support. Use `Shift+Enter`, then paste manually with `Ctrl+V` |
| OCR returns nothing | Check that `grim`, `slurp`, and `tesseract` (with language pack) are installed |

## How it works

```
wl-paste watcher → daemon → history store → Quickshell UI (QML)
                                  ↑
                      clipora CLI (toggle, ocr, ...)
```

Clipora runs lightweight background `wl-paste` watchers that record clipboard events directly to the local JSON history store. When toggled via global shortcut or CLI IPC, Quickshell displays a high-performance Wayland layer-shell surface without polling or heavy CPU usage.

## Development

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
node --test tests/*.test.js   # 50 tests
```

Tests cover history handling, editor undo stacks, the Vim engine, settings parsing, and shortcut conflict detection.

## Contributing

Issues and pull requests are welcome. Please open an issue first for larger changes. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Roadmap

- [ ] Global snippet and quick-template manager
- [ ] Export and import encrypted clipboard backup
- [ ] Packaging for Fedora Copr and Flathub

## License

[MIT](LICENSE) © 2026 Amir Ali and Clipora contributors
