# Installing Clipora on GNOME (Ubuntu 24.04 / GNOME 46)

Clipora runs natively on GNOME 46 as a GNOME Shell extension (`clipora@amirlogs.github.io`). It hooks directly into Mutter's clipboard signals and provides a native panel indicator and keyboard-driven popup menu.

> [!IMPORTANT]
> **Quickshell is NOT required on GNOME.**  
> You do **not** need `quickshell`, `wl-clipboard`, `wtype`, or containers (Distrobox) to run Clipora on GNOME.

---

## 1. Dependencies

On Ubuntu 24.04 / Debian 12:

```bash
sudo apt update && sudo apt install -y jq
```

*(Optional: for screen-region OCR text extraction via CLI)*:
```bash
sudo apt install -y tesseract-ocr tesseract-ocr-eng grim slurp
```

---

## 2. Installation

Run the installer via curl:

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

Or from local source:

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```

The installer detects GNOME, builds the shared ES modules, copies the extension into `~/.local/share/gnome-shell/extensions/clipora@amirlogs.github.io/`, compiles GSettings schemas, and links `clipora` CLI to `~/.local/bin/clipora`.

---

## 3. Wayland Session Restart Requirement

> [!WARNING]
> **GNOME Shell on Wayland does not automatically discover newly installed extensions in the running session.**  
> Running `gnome-extensions enable` immediately after installation will report that the extension does not exist.

### Steps to activate:
1. **Save your work.**
2. **Log out** of your Ubuntu session and **log back in**.
3. Enable the extension:
   ```bash
   gnome-extensions enable clipora@amirlogs.github.io
   ```
4. Verify the extension is loaded:
   ```bash
   gnome-extensions info clipora@amirlogs.github.io
   ```
5. Press <kbd>Super+V</kbd> to open Clipora!

---

## 4. Usage & Controls

| Action | Shortcut / Gesture |
|---|---|
| **Toggle popup** | <kbd>Super+V</kbd> (or click clipboard icon in top panel) |
| **Search** | Start typing to filter items by text or metadata |
| **Select & Copy** | Click or navigate with <kbd>↑</kbd> / <kbd>↓</kbd> then press <kbd>Enter</kbd> |
| **Pin / Unpin** | Press <kbd>P</kbd> on selected item |
| **Delete entry** | Press <kbd>Delete</kbd> on selected item |
| **Dismiss** | Press <kbd>Esc</kbd> |

---

## 5. Preferences

To customize extension settings (history limit, close-on-selection, auto-paste):

```bash
gnome-extensions prefs clipora@amirlogs.github.io
```

Or open the **Extensions** app from your application grid and click the settings gear next to Clipora.

---

## 6. Updating & Uninstalling

### Update to Latest Version
```bash
cd clipora
git pull
./scripts/install.sh --frontend=gnome
```
Then log out and log back in (or restart session).

### Uninstall
```bash
./scripts/uninstall.sh
```
Or manually:
```bash
gnome-extensions disable clipora@amirlogs.github.io
rm -rf ~/.local/share/gnome-shell/extensions/clipora@amirlogs.github.io
rm -f ~/.local/bin/clipora
```
