# Installation Overview

Clipora provides two distinct native frontends depending on your desktop environment:

1. **GNOME Shell Extension Frontend** (for GNOME 46 / Ubuntu 24.04)  
   Runs directly inside GNOME Shell. Does not require Quickshell, layer-shell protocols, or background daemons.
   👉 **[GNOME Installation Guide](installation-gnome.md)**

2. **Quickshell Overlay Frontend** (for COSMIC, Sway, Hyprland, KDE Wayland)  
   Runs as a high-performance Wayland layer-shell HUD overlay with an in-place two-pane Vim-capable editor.
   👉 **[Quickshell Installation Guide](installation-quickshell.md)**

---

## Quick Decision Table

| Your Desktop Environment | Recommended Frontend | Dedicated Guide |
|---|---|---|
| **Ubuntu 24.04 LTS (GNOME 46)** | GNOME Shell Extension | [installation-gnome.md](installation-gnome.md) |
| **Fedora Workstation (GNOME)** | GNOME Shell Extension | [installation-gnome.md](installation-gnome.md) |
| **COSMIC Desktop (`cosmic-comp`)** | Quickshell Overlay | [installation-quickshell.md](installation-quickshell.md) |
| **Sway / Hyprland / Wayfire** | Quickshell Overlay | [installation-quickshell.md](installation-quickshell.md) |
| **KDE Plasma (Wayland)** | Quickshell Overlay | [installation-quickshell.md](installation-quickshell.md) |

---

## Universal Installer

Clipora's installer automatically detects your desktop environment:

```bash
curl -fsSL https://raw.githubusercontent.com/amirlogs/clipora/main/scripts/install.sh | bash
```

Or from local source:

```bash
git clone https://github.com/amirlogs/clipora.git
cd clipora
./scripts/install.sh
```

You can force a specific frontend using `--frontend`:
```bash
./scripts/install.sh --frontend=gnome
./scripts/install.sh --frontend=quickshell
```

---

## Related Documentation

- **[Dependencies Matrix](dependencies.md)**: Full list of required and optional tools by desktop.
- **[Getting Started](getting-started.md)**: First-run orientation and core workflows.
- **[Troubleshooting Guide](troubleshooting.md)**: Common errors, diagnostic logs, and fixes.
