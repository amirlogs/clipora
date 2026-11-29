# Keyboard Shortcuts Reference

Clipora is designed from the ground up for full keyboard control.

## Global Shortcuts

| Shortcut | Action | Description |
|---|---|---|
| `Super + V` | Toggle Overlay | Opens Clipora if closed, closes if open |
| `Super + Shift + S` | Screen OCR | Launches interactive screen crosshair, copies text to clipboard silently |

> **Note for non-COSMIC desktops:** See the [README](../README.md#keybinding-setup-non-cosmic) for Sway and Hyprland bind configurations.

---

## Overlay & List Navigation

| Key | Context | Action |
|---|---|---|
| `↑` / `↓` | List | Move cursor through entries |
| `Home` / `End` | List | Jump to first or last entry |
| `PageUp` / `PageDown` | List | Jump 8 entries up or down |
| `Tab` | App | Switch focus between left entry list and right editor pane |
| `Shift + Tab` | App | Switch focus back from right editor pane to left list |
| `Ctrl + Tab` | App | Switch between **All** and **Pinned** tabs |
| `←` / `→` | App | Switch tabs (`←`) or focus right editor pane (`→`) |
| `Enter` | Entry | Paste selected entry into the active application |
| `Shift + Enter` | Entry | Copy selected entry to clipboard without auto-pasting |
| `Alt + Enter` | Entry | Open file or image in default desktop application (`xdg-open`) |
| `Ctrl + P` | Entry | Pin or unpin selected entry (pinned entries are never auto-pruned) |
| `Delete` | Entry | Delete selected entry (with undo toast notification) |
| `Ctrl + Z` | App | Undo last deleted entry |
| `Ctrl + O` | App | Trigger interactive Screen OCR |
| `Ctrl + ,` | App | Open Settings window |
| `F1` or `?` | List | Toggle built-in keyboard cheat sheet |
| `Esc` | App | Clear search filter, close dialogs, or dismiss overlay |

---

## Text Editor Panel Shortcuts

When focus is in the right-pane editor:

| Shortcut | Mode | Action |
|---|---|---|
| `Ctrl + V` or `Ctrl + Shift + V` | Normal / Insert | Paste text from system clipboard into editor |
| `Ctrl + C` | Normal / Visual | Copy selected text (or entire entry) to clipboard |
| `Ctrl + X` | Normal | Cut selection to clipboard |
| `Ctrl + Z` | Normal | Undo edit change |
| `Ctrl + Shift + Z` | Normal | Redo edit change |
| `Ctrl + A` | Normal | Select all text in entry |
| `Ctrl + F` | Normal | Find text in entry (`F3` / `Shift+F3` for next/previous) |
| `Ctrl + S` | Normal | Force immediate save of editor changes |

For Vim modal navigation, see [docs/vim-mode.md](vim-mode.md).
