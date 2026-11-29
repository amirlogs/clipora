# Clipora Troubleshooting Guide

---

## GNOME Extension Issues (Ubuntu 24.04 / GNOME 46)

### 1. `gnome-extensions enable clipora@amirlogs.github.io` fails or says extension does not exist
**Cause**: GNOME Shell on Wayland only detects new extensions during session startup.  
**Fix**:
1. Save open work.
2. Log out of Ubuntu and log back in.
3. Run `gnome-extensions enable clipora@amirlogs.github.io`.

### 2. Extension settings window gives an error
**Fix**: Ensure you have the latest version on `feat/gnome-extension` (which fixes `Gtk.Adjustment` in `prefs.js`). Re-run `./scripts/install.sh --frontend=gnome` and reopen preferences:
```bash
gnome-extensions prefs clipora@amirlogs.github.io
```

### 3. Check Real-Time Extension Logs
To view logs and debug events emitted by Clipora:
```bash
journalctl -f -o cat /usr/bin/gnome-shell | grep '\[Clipora\]'
```

---

## Quickshell Overlay Issues (COSMIC / Sway / Hyprland)

### 1. `exec: quickshell: not found`
**Cause**: Quickshell is not installed or not in `$PATH`.  
**Fix**:
- If you are on Ubuntu GNOME, install the GNOME extension instead: `./scripts/install.sh --frontend=gnome`.
- If you are on Fedora, enable Copr: `sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell`.
- If you are on Arch, install from AUR: `paru -S quickshell-git`.

### 2. `clipora: command not found`
**Fix**: Ensure `~/.local/bin` is in your `PATH`. Add this to your `~/.bashrc` or `~/.zshrc`:
```bash
export PATH="$HOME/.local/bin:$PATH"
```

### 3. `Enter` does not paste into the target application
**Cause**: `wtype` is not installed or your compositor does not support `zwp_virtual_keyboard_manager_v1`.  
**Fix**:
- Install `wtype` (e.g. `sudo apt install wtype` or `sudo dnf install wtype`).
- Alternatively, select the item with `Shift+Enter` (which copies it to your clipboard), then press `Ctrl+V` in your target application.

### 4. Background daemon does not start
**Fix**: Run the daemon in foreground mode to view real-time diagnostics:
```bash
clipora --daemon
```

### 5. Screen OCR returns blank text
**Fix**: Ensure language pack and capture tools are installed:
- Debian/Ubuntu: `sudo apt install tesseract-ocr tesseract-ocr-eng grim slurp`
- Fedora: `sudo dnf install tesseract tesseract-langpack-eng grim slurp`
- Arch: `sudo pacman -S tesseract tesseract-data-eng grim slurp`
