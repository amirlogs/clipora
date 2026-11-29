# Installing Clipora Quickshell Frontend (COSMIC, Sway, Hyprland, KDE)

The Quickshell frontend displays a Wayland layer-shell HUD overlay with real-time fuzzy search, a two-pane editor, undo/redo stacks, and full Vim keybindings.

This frontend is designed for Wayland compositors that implement `zwlr_layer_shell_v1` and `zwp_virtual_keyboard_manager_v1`.

---

## 1. Prerequisites & Dependencies

### Fedora 40 / 41 / 42
```bash
sudo dnf install -y wl-clipboard wtype jq tesseract tesseract-langpack-eng grim slurp
sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

### Arch Linux / Manjaro
```bash
sudo pacman -S --needed wl-clipboard wtype jq tesseract tesseract-data-eng grim slurp
paru -S quickshell-git
```

### KDE Plasma / Other Wayland Compositors
Ensure `quickshell` is available (e.g., via distro package, AUR, Copr, or Nix) along with `wl-clipboard` and `jq`.

---

## 2. Installation

Run the universal installer:

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

To configure the global shortcut automatically on COSMIC Desktop:
```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash -s -- --with-shortcut
```

Or from local git repository:
```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh --frontend=quickshell
```

---

## 3. First Run & Daemon Autostart

1. Start the daemon in the background:
   ```bash
   clipora --daemon &
   ```
2. Test opening the overlay:
   ```bash
   clipora toggle
   ```
3. Clipora installs an autostart desktop entry at `~/.config/autostart/clipora.desktop` so the background daemon starts automatically upon login.

---

## 4. Keybinding Configuration

### Sway (`~/.config/sway/config`)
```
bindsym $mod+v exec clipora toggle
bindsym $mod+Shift+s exec clipora ocr
```

### Hyprland (`~/.config/hypr/hyprland.conf`)
```
bind = SUPER, V, exec, clipora toggle
bind = SUPER SHIFT, S, exec, clipora ocr
```

### COSMIC Desktop
Run:
```bash
clipora install-shortcut
```
Or open COSMIC Settings -> Keyboard -> Custom Shortcuts and bind `Super+V` to `clipora toggle`.

---

## 5. Updating & Uninstalling

### Update
```bash
cd clipora
git pull
./scripts/install.sh --frontend=quickshell
```

### Uninstall
```bash
./scripts/uninstall.sh
```
Or manually:
```bash
clipora kill
rm -rf ~/.local/share/clipora ~/.local/bin/clipora ~/.local/share/applications/clipora.desktop ~/.config/autostart/clipora.desktop
```
