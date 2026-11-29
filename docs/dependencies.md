# Clipora Dependencies Matrix

Clipora maintains two independent frontends. Please verify dependencies for your specific environment below.

---

## Comparison Matrix

| Dependency | Purpose | GNOME Extension (Ubuntu 24.04) | Quickshell (COSMIC / Sway / Hyprland) | Fallback / Behavior if Missing |
|---|---|:---:|:---:|---|
| `gnome-shell` (>= 46) | Shell extension runtime | **Required** | N/A | Extension cannot load |
| `quickshell` (Qt 6.6+) | Layer-shell QML runtime | **Not needed** | **Required** | Daemon fails with `quickshell: not found` |
| `wl-clipboard` | `wl-paste` & `wl-copy` | **Not needed** | **Required** | Clipboard capture and offer fails |
| `jq` | JSON parsing & CLI helpers | **Required** | **Required** | Installer and CLI tools fail |
| `wtype` | Virtual keyboard auto-paste | **Not needed** | Optional | Copies entry to clipboard; user presses `Ctrl+V` |
| `tesseract` + language pack | Local OCR text recognition | Optional | Optional | `clipora ocr` prints missing engine notice |
| `grim` + `slurp` | Screen region capture | Optional | Optional | `clipora ocr` cannot capture screen area |
| `xdg-utils` | Open external files / URLs | Optional | Optional | External file open fails |

---

## Package Installation by Distribution

### Ubuntu 24.04 / Debian 12 (GNOME 46)
Required packages:
```bash
sudo apt update && sudo apt install -y jq
```

Optional (for CLI Screen OCR):
```bash
sudo apt install -y tesseract-ocr tesseract-ocr-eng grim slurp
```

---

### Fedora 40 / 41 / 42 (COSMIC / Sway / Hyprland)
Required packages:
```bash
sudo dnf install -y wl-clipboard jq
sudo dnf copr enable -y outis/quickshell && sudo dnf install -y quickshell
```

Optional (for auto-pasting and OCR):
```bash
sudo dnf install -y wtype tesseract tesseract-langpack-eng grim slurp
```

---

### Arch Linux / Manjaro
Required packages:
```bash
sudo pacman -S --needed wl-clipboard jq
paru -S quickshell-git
```

Optional (for auto-pasting and OCR):
```bash
sudo pacman -S --needed wtype tesseract tesseract-data-eng grim slurp
```
