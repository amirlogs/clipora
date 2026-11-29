<div align="center">

<img src="assets/icons/clipora.svg" alt="Clipora Logo" width="108" height="108" style="margin-bottom: 8px;" />

# Clipora

### Modern, Keyboard-Driven Wayland Clipboard Manager for Linux

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg?style=flat-square)](LICENSE)
[![Platform: Wayland](https://img.shields.io/badge/Platform-Wayland%20%2F%20Linux-purple.svg?style=flat-square)](https://wayland.freedesktop.org/)
[![Tests: 50 Passing](https://img.shields.io/badge/Tests-50%20Passing-success.svg?style=flat-square)](#testing)
[![Desktops](https://img.shields.io/badge/Desktop-COSMIC%20·%20GNOME%20·%20Sway%20·%20Hyprland%20·%20KDE-informational.svg?style=flat-square)](#requirements)

<p align="center">
  <a href="#-features">Features</a> •
  <a href="#-screenshots">Screenshots</a> •
  <a href="#-installation">Installation</a> •
  <a href="#-keyboard-shortcuts">Keyboard Shortcuts</a> •
  <a href="#-themes--appearance">Themes</a> •
  <a href="#-cli--ipc-usage">CLI & IPC</a> •
  <a href="#-license">License</a>
</p>

---

<img src="assets/screenshots/clipboard-main.jpg" alt="Clipora Clipboard Overlay" width="920" style="border-radius: 8px; box-shadow: 0 8px 24px rgba(0,0,0,0.45); border: 1px solid rgba(255,255,255,0.1);" />

</div>

---

## ✨ Features

<table>
  <tr>
    <td width="50%">
      <h3>⚡ Instant Search & Categorization</h3>
      Real-time fuzzy search across rich text, codes, URLs, and image entries. Organize effortlessly with <b>All</b> and <b>Pinned</b> workspace tabs, plus quick filters for <i>All types</i>, <i>Text</i>, and <i>Images</i>.
    </td>
    <td width="50%">
      <h3>📝 Two-Pane Live Text Editor</h3>
      Never switch apps just to tweak a snippet. Edit clipboard entries directly in the right panel with coalesced multi-step <code>Ctrl+Z</code> / <code>Ctrl+Shift+Z</code> undo/redo, in-entry search (<code>Ctrl+F</code>), and debounced auto-sync.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <h3>⌨️ Built-in Modal Vim Engine</h3>
      Toggle Vim mode for full keyboard efficiency: modal navigation (<code>h/j/k/l</code>, <code>w/b/e</code>, <code>0/$</code>), operator commands (<code>ciw</code>, <code>di(</code>, <code>dd</code>, <code>yy</code>, <code>p/P</code>), Visual Line/Block modes, and <code>/</code> search.
    </td>
    <td width="50%">
      <h3>🔍 Silent Screen-Region OCR</h3>
      Extract text from anywhere on your screens with interactive region capture (<code>Super+Shift+S</code> or <code>Ctrl+O</code>). Powered by local <code>tesseract</code> + <code>grim</code>, copying text silently straight to your clipboard.
    </td>
  </tr>
  <tr>
    <td width="50%">
      <h3>🎨 Modern Cross-Desktop Theming</h3>
      7 meticulously crafted palettes: <b>Dark Slate</b>, <b>Clean Light</b>, <b>OLED Black</b>, <b>Catppuccin Mocha</b>, <b>Nord Frost</b>, <b>Dracula</b>, and <b>Auto System</b>. Supports accent swatches, card opacity, and backdrop dimming.
    </td>
    <td width="50%">
      <h3>🛡️ Privacy-First & Retention Control</h3>
      Respects <code>x-kde-passwordManagerHint</code> and sensitive clipboard flags so passwords are never stored. Configurable retention limits (<code>100</code>–<code>1000</code> or <code>Unlimited</code>), age-based pruning, and orphaned image cleanup.
    </td>
  </tr>
</table>

---

## 📸 Screenshots

<div align="center">

### Main Clipboard HUD & Image Inspection
<img src="assets/screenshots/clipboard-main.jpg" alt="Clipora Main HUD" width="880" style="border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);" />
<p><i>Fluid two-pane layout with instant search, All/Pinned tabs, and detailed image preview (dimensions, file size, MIME type).</i></p>

<br/>

### Settings & Configuration Center
<img src="assets/screenshots/settings-general.jpg" alt="Clipora Settings Center" width="880" style="border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);" />
<p><i>Full visual preferences for startup behavior, global keybinding recorder with conflict detection, OCR languages, and appearance.</i></p>

</div>

---

## 🚀 Installation

### One-Line Quick Install (Recommended)

Installs the latest release into `~/.local/share/clipora` and links the CLI to `~/.local/bin/clipora`:

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

> **Tip:** To automatically register `Super + V` in COSMIC shortcuts during installation, pass `--with-shortcut`:
> ```bash
> curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash -s -- --with-shortcut
> ```

---

### Package Dependencies

<details open>
<summary><b>Fedora 40 / 41 / 42 / 44 (COSMIC & Wayland)</b></summary>

```bash
sudo dnf install -y quickshell wl-clipboard wtype jq perl-JSON-PP tesseract tesseract-langpack-eng grim slurp
```
</details>

<details>
<summary><b>Arch Linux / Manjaro</b></summary>

```bash
sudo pacman -S --needed quickshell wl-clipboard wtype jq perl tesseract tesseract-data-eng grim slurp
```
</details>

<details>
<summary><b>Ubuntu / Debian</b></summary>

```bash
sudo apt update && sudo apt install -y wl-clipboard wtype jq libjson-pp-perl tesseract-ocr tesseract-ocr-eng grim slurp
```
*(Requires quickshell installed or built on your system)*
</details>

<details>
<summary><b>Clone from Source</b></summary>

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```
</details>

---

## ⌨️ Keyboard Shortcuts

Clipora is built for fast, frictionless keyboard control.

### Global Shortcuts

| Shortcut | Action | Description |
|---|---|---|
| <kbd>Super</kbd> + <kbd>V</kbd> | Toggle Overlay | Opens Clipora if closed, dismisses if open |
| <kbd>Super</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd> | Screen OCR | Launches interactive screen crosshair, copies text to clipboard |

### Navigation & Actions

| Key | Context | Action |
|---|---|---|
| <kbd>↑</kbd> / <kbd>↓</kbd> | List | Navigate entries (with smooth acceleration) |
| <kbd>←</kbd> / <kbd>→</kbd> | List / Editor | Cycle between **All** / **Pinned** tabs (<kbd>←</kbd>), or move focus to editor (<kbd>→</kbd>) |
| <kbd>Tab</kbd> / <kbd>Shift</kbd> + <kbd>Tab</kbd> | App | Switch focus between left entry list and right editor pane |
| <kbd>Ctrl</kbd> + <kbd>Tab</kbd> | App | Toggle between **All** and **Pinned** tabs |
| <kbd>Enter</kbd> | Entry | Paste selected entry into current application |
| <kbd>Shift</kbd> + <kbd>Enter</kbd> | Entry | Copy selected entry to clipboard without auto-pasting |
| <kbd>Alt</kbd> + <kbd>Enter</kbd> | Entry | Open file or image in external default app (`xdg-open`) |
| <kbd>Ctrl</kbd> + <kbd>P</kbd> | Entry | Pin / unpin selected entry (pinned items are never auto-pruned) |
| <kbd>Delete</kbd> | Entry | Delete selected entry (with undo toast notification) |
| <kbd>Ctrl</kbd> + <kbd>Z</kbd> | App | Undo last deleted entry |
| <kbd>Ctrl</kbd> + <kbd>O</kbd> | App | Trigger Screen OCR selection |
| <kbd>Ctrl</kbd> + <kbd>,</kbd> | App | Open Settings window |
| <kbd>F1</kbd> or <kbd>?</kbd> | List | Toggle built-in shortcut cheat-sheet |
| <kbd>Esc</kbd> | App | Clear search filter, close popovers, or dismiss overlay |

### Right-Pane Editor Shortcuts

| Shortcut | Mode | Description |
|---|---|---|
| <kbd>Ctrl</kbd> + <kbd>V</kbd> or <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>V</kbd> | Normal / Insert | Paste text from system clipboard directly into editor |
| <kbd>Ctrl</kbd> + <kbd>C</kbd> | Normal / Visual | Copy selected text (or entire entry) to clipboard |
| <kbd>Ctrl</kbd> + <kbd>X</kbd> | Normal | Cut current selection |
| <kbd>Ctrl</kbd> + <kbd>Z</kbd> | Normal | Undo editor change |
| <kbd>Ctrl</kbd> + <kbd>Shift</kbd> + <kbd>Z</kbd> | Normal | Redo editor change |
| <kbd>Ctrl</kbd> + <kbd>A</kbd> | Normal | Select all text in entry |
| <kbd>Ctrl</kbd> + <kbd>F</kbd> | Normal | Find inside current entry (<kbd>F3</kbd> for next match) |

<details>
<summary><b>Vim Mode Cheat Sheet</b></summary>

When enabled in **Settings → Editor → Vim Mode**:

- **Modes**:
  - `i` / `a` / `I` / `A` — Enter Insert mode (at cursor, after cursor, line start, line end)
  - `jk` or <kbd>Esc</kbd> — Return to Normal mode
  - `v` / `V` / <kbd>Ctrl</kbd> + <kbd>V</kbd> — Visual / Visual Line / Visual Block mode
  - `/` — In-entry search mode (`n` next match, `N` previous match)
- **Motions**:
  - `h` `j` `k` `l` — Left, down, up, right
  - `w` `b` `e` — Next word, previous word, word end
  - `0` `$` `^` — Line start, line end, first non-whitespace
  - `gg` `G` — Document start, document end
  - `f{char}` / `t{char}` — Jump forward to/until character on current line
- **Operators**:
  - `dd` / `yy` — Delete line / Yank (copy) line
  - `p` / `P` — Paste after cursor / Paste before cursor (from yank buffer or system clipboard)
  - `x` / `X` — Delete character under cursor / Delete character before cursor
  - `ciw` / `diw` — Change / delete inner word
  - `ci"` / `di(` — Change / delete inside quotes or parentheses
  - `C` / `D` — Change / delete to end of line
  - `u` / <kbd>Ctrl</kbd> + <kbd>R</kbd> — Undo / Redo
</details>

---

## 🎨 Themes & Appearance

Clipora includes a cross-desktop theme resolver that automatically harmonizes with your system appearance or allows explicit selection:

<div align="center">

| Theme | Type | Style Details |
|---|---|---|
| **Dark Slate** | Dark | Balanced charcoal `#16181c` with ice-blue accent `#89b4fa` |
| **OLED Black** | Dark | True pitch black `#000000` with electric blue `#58a6ff` |
| **Clean Light** | Light | Crisp daylight `#ffffff` card with deep navy `#0969da` |
| **Catppuccin Mocha** | Pastel Dark | Soothing `#1e1e2e` card with mauve accent `#cba6f7` |
| **Nord Frost** | Arctic Dark | Cool arctic slate `#2e3440` with frost cyan `#88c0d0` |
| **Dracula** | Vibrant Dark | Classic `#282a36` with neon purple `#bd93f9` |
| **System Auto** | Adaptive | Automatically matches FreeDesktop portal / GNOME / COSMIC / KDE dark mode |

</div>

- **Highlight Tints**: Choose between *Default*, *Purple*, *Blue*, *Teal*, *Green*, *Amber*, and *Coral*.
- **Live Preview Scenarios**: Test card transparency and scrim dimming against vibrant wallpaper sunsets, active code editor windows, or high-contrast checkerboard transparency grids in **Settings → Appearance**.

---

## ⚙️ CLI & IPC Usage

Clipora includes a full CLI binary (`clipora`) that communicates with the background daemon over native Wayland IPC:

```bash
# Toggle the overlay window (open if closed, close if open)
clipora toggle

# Open or close explicitly
clipora open
clipora close

# Check daemon and overlay status ("opened" or "closed")
clipora status

# Launch Screen OCR interactive capture (copies silently to clipboard)
clipora ocr

# Open Settings Window
clipora settings

# Run daemon in foreground (for development or debugging)
clipora --daemon

# Terminate daemon and background watchers
clipora kill
```

---

## 🧪 Testing

Clipora features comprehensive automated unit testing verifying history serialization, sorting, debounce logic, editor undo stacks, Vim operators, and shortcut conflict detection:

```bash
node --test tests/*.test.js
```

```
✔ cursor navigation across lines preserves preferred column
✔ word navigation and selection work predictably
✔ insertText replaces selection and coalesces word-char typing
✔ deleteBackward and deleteForward handle selections, words, and undo
✔ normalizeEntry gives text entries an id, timestamps and defaults
✔ parseHistory migrates legacy entries and deduplicates exact content
✔ setPinned toggles state without changing order
✔ displayRows filters by tab and keeps original history indices
✔ defaultConfig has no conflicts and separates Normal and Vim profiles
✔ clipora-ocr extracts text from rendered PNG using tesseract
✔ parseSettings handles invalid JSON and clamps invalid numbers safely
✔ normal mode motions: h,j,k,l,w,b,e,0,$,gg,G
✔ insert mode entry (i,a,I,A), jk exit, and undo/redo (u, Ctrl+r)
✔ dd, yy, p, P, and x operate with linewise and charwise registers
✔ text objects and operator-motions: ciw, diw, daw, ci", ci(, cw, dw, C, D

ℹ tests 50 | pass 50 | fail 0
```

---

## 💻 Requirements

- **Operating System**: Linux (Fedora 40+, Arch Linux, Ubuntu 24.04+, Debian 12+, openSUSE)
- **Compositor**: Wayland (`cosmic-comp`, `sway`, `hyprland`, `mutter` / GNOME Wayland, `kwin` / KDE Plasma)
- **Protocols**: `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1`
- **Core Runtime**: `quickshell`, `wl-clipboard`, `wtype`, `jq`

---

## 📄 License

- Distributed under the [MIT License](LICENSE).
- Copyright © 2026 Amir Ali and Clipora contributors.
