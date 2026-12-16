#!/usr/bin/env bash
set -euo pipefail

REPO_SLUG="amirlogs/clipora"
RELEASE_INSTALL_DIR="$HOME/.local/share/clipora"
GNOME_EXT_DIR="$HOME/.local/share/gnome-shell/extensions/clipora@amirlogs.github.io"
FROM_RELEASE=false
WITH_SHORTCUT=false
WITH_OCR=false
SKIP_OCR=false
NO_START=false
AUTO_YES=false
VERSION="latest"
FRONTEND="auto"

if [[ -t 1 ]]; then
  C_BOLD=$'\033[1m'
  C_DIM=$'\033[2m'
  C_CYAN=$'\033[36m'
  C_MAGENTA=$'\033[35m'
  C_BLUE=$'\033[34m'
  C_GREEN=$'\033[32m'
  C_YELLOW=$'\033[33m'
  C_RED=$'\033[31m'
  C_RESET=$'\033[0m'
else
  C_BOLD="" C_DIM="" C_CYAN="" C_MAGENTA="" C_BLUE="" C_GREEN="" C_YELLOW="" C_RED="" C_RESET=""
fi

ui_banner() {
  echo ""
  echo "${C_CYAN}${C_BOLD}    ╭─────╮${C_RESET}   ${C_CYAN}${C_BOLD} ██████╗██╗     ██╗██████╗  ██████╗ ██████╗  █████╗ ${C_RESET}"
  echo "${C_CYAN}${C_BOLD}    │ ▄▄▄ │${C_RESET}   ${C_BLUE}${C_BOLD}██╔════╝██║     ██║██╔══██╗██╔═══██╗██╔══██╗██╔══██╗${C_RESET}"
  echo "${C_CYAN}${C_BOLD}    │ ─── │${C_RESET}   ${C_MAGENTA}${C_BOLD}██║     ██║     ██║██████╔╝██║   ██║██████╔╝███████║${C_RESET}"
  echo "${C_CYAN}${C_BOLD}    │ ─── │${C_RESET}   ${C_MAGENTA}${C_BOLD}██║     ██║     ██║██╔═══╝ ██║   ██║██╔══██╗██╔══██║${C_RESET}"
  echo "${C_CYAN}${C_BOLD}    ╰─────╯${C_RESET}   ${C_CYAN}${C_BOLD}╚██████╗███████╗██║██║     ╚██████╔╝██║  ██║██║  ██║${C_RESET}"
  echo "${C_DIM}               ╚═════╝╚══════╝╚═╝╚═╝      ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝${C_RESET}"
  echo "${C_DIM}               Fast, keyboard-driven clipboard manager · Vim · OCR${C_RESET}"
  echo "${C_DIM}  ──────────────────────────────────────────────────────────────────────────${C_RESET}"
}
ui_step() { echo "${C_CYAN}${C_BOLD}==>${C_RESET} $1"; }
ui_ok()   { echo "${C_GREEN}[OK]${C_RESET}   $1"; }
ui_warn() { echo "${C_YELLOW}[WARN]${C_RESET} $1" >&2; }
ui_info() { echo "${C_DIM}[INFO]${C_RESET} $1"; }

detect_frontend() {
  local forced="${1:-auto}"
  local desktop="${2:-${XDG_CURRENT_DESKTOP:-}}"

  if [[ "$forced" == "gnome" ]]; then
    echo "gnome"
    return 0
  fi
  if [[ "$forced" == "quickshell" ]]; then
    echo "quickshell"
    return 0
  fi

  # Auto detection based on desktop environment
  if [[ "$desktop" =~ [Gg][Nn][Oo][Mm][Ee] ]] || [[ "$desktop" =~ [Mm][Uu][Tt][Tt][Ee][Rr] ]] || [[ "$desktop" =~ [Uu][Bb][Uu][Nn][Tt][Uu] ]]; then
    echo "gnome"
    return 0
  fi

  echo "quickshell"
}

if [[ "${1:-}" == "--detect-frontend-only" ]]; then
  detect_frontend "${2:-auto}" "${3:-${XDG_CURRENT_DESKTOP:-}}"
  exit 0
fi

while (( $# > 0 )); do
  case "$1" in
    --from-release) FROM_RELEASE=true; shift ;;
    --with-shortcut) WITH_SHORTCUT=true; shift ;;
    --with-ocr) WITH_OCR=true; shift ;;
    --skip-ocr) SKIP_OCR=true; shift ;;
    --no-start) NO_START=true; shift ;;
    -y|--yes) AUTO_YES=true; shift ;;
    --version) VERSION="${2:-latest}"; shift 2 ;;
    --frontend) FRONTEND="${2:-auto}"; shift 2 ;;
    --frontend=*) FRONTEND="${1#*=}"; shift ;;
    -h|--help)
      cat <<'EOF'
Usage: install.sh [OPTIONS]

Options:
  --frontend <auto|quickshell|gnome>  Select frontend (default: auto)
  --from-release                      Download and install latest GitHub release archive
  --version <tag>                     Install a specific release tag (default: latest)
  --with-shortcut                     Optionally configure Super + V in COSMIC shortcuts
  --with-ocr                          Install optional Screen OCR tools
  --skip-ocr                          Skip installing optional Screen OCR tools without prompting
  --no-start                          Do not start/restart the background daemon after install
  -h, --help                          Show this help message
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

SELECTED_FRONTEND="$(detect_frontend "$FRONTEND" "${XDG_CURRENT_DESKTOP:-}")"
CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-Wayland}"
ui_banner
ui_info "Desktop: $CURRENT_DESKTOP | Frontend: $SELECTED_FRONTEND"

# Detect whether we are running from an existing local checkout
SCRIPT_SOURCE="${BASH_SOURCE[0]:-}"
LOCAL_REPO_DIR=""
if [[ -n "$SCRIPT_SOURCE" && -f "$SCRIPT_SOURCE" ]]; then
  CANDIDATE_DIR="$(cd "$(dirname "$SCRIPT_SOURCE")/.." && pwd)"
  if [[ -f "$CANDIDATE_DIR/main.qml" && -x "$CANDIDATE_DIR/bin/clipora" ]]; then
    LOCAL_REPO_DIR="$CANDIDATE_DIR"
  fi
fi

if [[ "$FROM_RELEASE" == "true" || -z "$LOCAL_REPO_DIR" ]]; then
  if ! command -v curl >/dev/null 2>&1; then
    echo "Error: curl is required to download the release archive." >&2
    exit 1
  fi
  if ! command -v tar >/dev/null 2>&1; then
    echo "Error: tar is required to extract the release archive." >&2
    exit 1
  fi

  if [[ "$VERSION" == "latest" ]]; then
    TARBALL_URL="https://github.com/$REPO_SLUG/releases/latest/download/clipora.tar.gz"
  else
    TARBALL_URL="https://github.com/$REPO_SLUG/releases/download/$VERSION/clipora.tar.gz"
  fi

  TMP_DIR="$(mktemp -d)"
  trap 'rm -rf "$TMP_DIR"' EXIT

  echo "==> Downloading release ($VERSION) from GitHub..."
  curl -fsSL "$TARBALL_URL" -o "$TMP_DIR/release.tar.gz"

  rm -rf "$RELEASE_INSTALL_DIR"
  mkdir -p "$RELEASE_INSTALL_DIR"
  tar -xzf "$TMP_DIR/release.tar.gz" -C "$RELEASE_INSTALL_DIR"

  if [[ ! -f "$RELEASE_INSTALL_DIR/main.qml" ]]; then
    SUBDIR="$(find "$RELEASE_INSTALL_DIR" -mindepth 1 -maxdepth 1 -type d | head -n 1)"
    if [[ -n "$SUBDIR" && -f "$SUBDIR/main.qml" ]]; then
      cp -a "$SUBDIR"/. "$RELEASE_INSTALL_DIR"/
      rm -rf "$SUBDIR"
    fi
  fi

  INSTALL_DIR="$RELEASE_INSTALL_DIR"
else
  INSTALL_DIR="$LOCAL_REPO_DIR"
fi

# ==============================================================================
# GNOME Shell Extension Installation Path
# ==============================================================================
if [[ "$SELECTED_FRONTEND" == "gnome" ]]; then
  ui_step "[1/4] Checking Qt6 QML dependencies for GNOME..."

  check_gnome_qt_deps() {
    command -v python3 >/dev/null 2>&1 || return 1
    python3 -c "
import sys
from PyQt6.QtWidgets import QApplication
from PyQt6.QtQml import QQmlApplicationEngine
app = QApplication(sys.argv)
eng = QQmlApplicationEngine()
for i, mod in enumerate([
    'import QtQuick; import QtQuick.Window; Window { visible: false }',
    'import QtQuick; import QtQuick.Shapes; Shape {}',
    'import QtQuick; import QtQml.WorkerScript; WorkerScript {}',
    'import QtQuick; import Qt.labs.platform as P; P.SystemTrayIcon {}',
], start=1):
    eng.loadData(mod.encode())
    if len(eng.rootObjects()) != i:
        sys.exit(1)
" >/dev/null 2>&1
  }

  install_gnome_qt_deps() {
    if command -v apt-get >/dev/null 2>&1; then
      ui_step "Installing PyQt6 & Qt6 QML modules via apt-get..."
      sudo apt-get update && sudo apt-get install -y \
        python3-pyqt6 python3-pyqt6.qtquick \
        qml6-module-qtquick qml6-module-qtquick-controls \
        qml6-module-qtquick-layouts qml6-module-qtquick-window \
        qml6-module-qtquick-shapes qml6-module-qtqml-workerscript \
        qml6-module-qtqml-models qml6-module-qt-labs-platform
    elif command -v dnf >/dev/null 2>&1; then
      ui_step "Installing PyQt6 & Qt6 QML modules via dnf..."
      sudo dnf install -y python3-pyqt6 qt6-qtdeclarative qt6-qt5compat
    elif command -v pacman >/dev/null 2>&1; then
      ui_step "Installing PyQt6 & Qt6 QML modules via pacman..."
      sudo pacman -S --needed --noconfirm python-pyqt6 qt6-declarative
    else
      return 1
    fi
  }

  QT_READY=false
  if check_gnome_qt_deps; then
    QT_READY=true
    ui_ok "PyQt6 & Qt6 QML runtime modules detected."
  else
    if [[ "$AUTO_YES" == "true" ]]; then
      install_gnome_qt_deps && check_gnome_qt_deps && QT_READY=true || true
    elif [[ -t 0 ]]; then
      read -r -p "Install required PyQt6 / Qt6 QML runtime packages now? [Y/n] " qt_reply || true
      if [[ -z "$qt_reply" || "$qt_reply" =~ ^[Yy]$ ]]; then
        install_gnome_qt_deps && check_gnome_qt_deps && QT_READY=true || true
      fi
    fi
    if [[ "$QT_READY" != "true" ]]; then
      ui_warn "PyQt6 QtQuick QML modules are missing. Install them before launching Clipora:"
      echo "  Ubuntu/Debian/Kali: sudo apt-get install -y python3-pyqt6 python3-pyqt6.qtquick qml6-module-qtquick qml6-module-qtquick-controls qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-shapes qml6-module-qtqml-workerscript qml6-module-qtqml-models qml6-module-qt-labs-platform" >&2
    fi
  fi

  ui_step "[2/4] Setting up Clipora GNOME Shell bridge extension..."
  if [[ -x "$INSTALL_DIR/scripts/build-gnome-extension.sh" ]]; then
    "$INSTALL_DIR/scripts/build-gnome-extension.sh" >/dev/null 2>&1 || true
  fi

  mkdir -p "$(dirname "$GNOME_EXT_DIR")"
  rm -rf "$GNOME_EXT_DIR"
  cp -r "$INSTALL_DIR/gnome-extension/clipora@amirlogs.github.io" "$GNOME_EXT_DIR"

  if command -v glib-compile-schemas >/dev/null 2>&1; then
    glib-compile-schemas "$GNOME_EXT_DIR/schemas" 2>/dev/null || true
  fi
  if command -v gnome-extensions >/dev/null 2>&1; then
    gnome-extensions enable clipora@amirlogs.github.io 2>/dev/null || true
  fi
  ui_ok "GNOME Shell extension installed to $GNOME_EXT_DIR"

  ui_step "[3/4] Installing Clipora QML UI, host, icons, and launcher..."
  mkdir -p "$RELEASE_INSTALL_DIR"
  rm -rf "$RELEASE_INSTALL_DIR/gnome-qt" "$RELEASE_INSTALL_DIR/Ui" "$RELEASE_INSTALL_DIR/qs" "$RELEASE_INSTALL_DIR/Commons" "$RELEASE_INSTALL_DIR/i18n" "$RELEASE_INSTALL_DIR/assets"
  cp "$INSTALL_DIR/"*.qml "$INSTALL_DIR/"*.js "$RELEASE_INSTALL_DIR/" 2>/dev/null || true
  cp -r "$INSTALL_DIR/gnome-qt" "$RELEASE_INSTALL_DIR/gnome-qt"
  cp -r "$INSTALL_DIR/Ui" "$INSTALL_DIR/qs" "$INSTALL_DIR/Commons" "$INSTALL_DIR/i18n" "$INSTALL_DIR/assets" "$RELEASE_INSTALL_DIR/" 2>/dev/null || true
  mkdir -p "$RELEASE_INSTALL_DIR/bin"
  cp -r "$INSTALL_DIR/bin/." "$RELEASE_INSTALL_DIR/bin/"
  chmod +x "$RELEASE_INSTALL_DIR/bin/clipora" "$RELEASE_INSTALL_DIR/bin/clipora-"* 2>/dev/null || true
  chmod +x "$RELEASE_INSTALL_DIR/gnome-qt/clipora_qt.py" 2>/dev/null || true

  mkdir -p "$HOME/.local/bin"
  ln -sf "$RELEASE_INSTALL_DIR/bin/clipora" "$HOME/.local/bin/clipora"

  # Desktop application launcher (shows Clipora in GNOME App Launcher)
  mkdir -p "$HOME/.local/share/applications"
  sed "s|^Exec=clipora toggle|Exec=$HOME/.local/bin/clipora toggle|" \
    "$INSTALL_DIR/assets/clipora.desktop" > "$HOME/.local/share/applications/clipora.desktop"
  if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
  fi

  # Application icons
  if [[ -d "$INSTALL_DIR/assets/icons/hicolor" ]]; then
    mkdir -p "$HOME/.local/share/icons"
    cp -r "$INSTALL_DIR/assets/icons/hicolor" "$HOME/.local/share/icons/"
    if command -v gtk-update-icon-cache >/dev/null 2>&1; then
      gtk-update-icon-cache -q -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
    fi
  fi

  # Autostart entry (starts Clipora daemon automatically on login)
  mkdir -p "$HOME/.config/autostart"
  sed "s|^Exec=clipora --daemon|Exec=$HOME/.local/bin/clipora --daemon|" \
    "$INSTALL_DIR/assets/clipora-autostart.desktop" > "$HOME/.config/autostart/clipora.desktop"
  ui_ok "App launcher, icons, and autostart configured."

  ui_step "[4/4] Starting Clipora background service..."
  if [[ "$NO_START" != "true" && "$QT_READY" == "true" && ( -n "${WAYLAND_DISPLAY:-}" || -n "${DISPLAY:-}" ) ]]; then
    "$HOME/.local/bin/clipora" kill >/dev/null 2>&1 || true
    setsid "$HOME/.local/bin/clipora" --daemon >/dev/null 2>&1 </dev/null &
    ui_ok "Clipora daemon started in background."
  else
    ui_info "Daemon startup skipped (pass 'clipora --daemon' or log back in to start automatically)."
  fi

  echo ""
  echo "${C_GREEN}${C_BOLD}  Clipora GNOME installation complete!${C_RESET}"
  echo "${C_DIM}  ────────────────────────────────────────────────────────────${C_RESET}"
  echo "  ${C_BOLD}IMPORTANT (GNOME Wayland):${C_RESET}"
  echo "  GNOME Shell only discovers new/updated extensions on session startup."
  echo ""
  echo "  Next steps:"
  echo "  1. Save your work and ${C_BOLD}log out and log back in${C_RESET}."
  echo "  2. Enable the extension:"
  echo "     ${C_CYAN}gnome-extensions enable clipora@amirlogs.github.io${C_RESET}"
  echo "  3. Verify:"
  echo "     ${C_CYAN}gnome-extensions info clipora@amirlogs.github.io${C_RESET}"
  echo "  4. Press ${C_BOLD}Super+V${C_RESET} (or launch ${C_BOLD}Clipora${C_RESET} from the App Launcher)."
  echo "${C_DIM}  ────────────────────────────────────────────────────────────${C_RESET}"
  exit 0
fi

# ==============================================================================
# Quickshell Wayland Installation Path (COSMIC / Sway / Hyprland / KDE)
# ==============================================================================

# Verify Wayland environment
if [[ -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "Warning: WAYLAND_DISPLAY is not set. Clipora Quickshell UI requires an active Wayland compositor." >&2
fi

# Check required dependencies for Quickshell
MISSING_REQ=()
if ! command -v quickshell >/dev/null 2>&1; then
  MISSING_REQ+=("quickshell  (quickshell is not packaged for Ubuntu 24.04; use GNOME mode, a newer Ubuntu, or another supported distro)")
fi
if ! command -v wl-paste >/dev/null 2>&1 || ! command -v wl-copy >/dev/null 2>&1; then
  MISSING_REQ+=("wl-clipboard (Wayland clipboard utilities: wl-paste, wl-copy)")
fi
if ! command -v jq >/dev/null 2>&1; then
  MISSING_REQ+=("jq           (Command-line JSON processor)")
fi

if (( ${#MISSING_REQ[@]} > 0 )); then
  echo "" >&2
  echo "Error: Missing required dependencies:" >&2
  for dep in "${MISSING_REQ[@]}"; do
    echo "  - $dep" >&2
  done
  echo "" >&2
  echo "Please install the missing tools using your system package manager and re-run install.sh." >&2
  echo "See README.md for distro-specific installation commands." >&2
  exit 1
fi

# Inform about optional dependencies
if ! command -v wtype >/dev/null 2>&1; then
  echo "Notice: 'wtype' is not installed. Direct auto-pasting on Enter will be disabled (copying to clipboard works; paste with Ctrl+V)." >&2
fi
if ! command -v tesseract >/dev/null 2>&1 || ! command -v grim >/dev/null 2>&1 || ! command -v slurp >/dev/null 2>&1; then
  echo "Notice: 'tesseract', 'grim', or 'slurp' not installed. Screen-region OCR will be unavailable until installed." >&2
fi

# 1. Install / Link launcher binary
mkdir -p "$HOME/.local/bin"
chmod +x "$INSTALL_DIR/bin/clipora" "$INSTALL_DIR/bin/clipora-"* "$INSTALL_DIR/capture.sh" 2>/dev/null || true
ln -sf "$INSTALL_DIR/bin/clipora" "$HOME/.local/bin/clipora"

# 2. Install desktop application launcher
mkdir -p "$HOME/.local/share/applications"
cp "$INSTALL_DIR/assets/clipora.desktop" "$HOME/.local/share/applications/clipora.desktop"

# 3. Install application icons
if [[ -d "$INSTALL_DIR/assets/icons/hicolor" ]]; then
  mkdir -p "$HOME/.local/share/icons"
  cp -r "$INSTALL_DIR/assets/icons/hicolor" "$HOME/.local/share/icons/"
  if command -v gtk-update-icon-cache >/dev/null 2>&1; then
    gtk-update-icon-cache -q -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
  fi
fi

# 4. Install autostart entry
mkdir -p "$HOME/.config/autostart"
cp "$INSTALL_DIR/assets/clipora-autostart.desktop" "$HOME/.config/autostart/clipora.desktop"

# 5. Optional COSMIC global shortcut (never forced)
configure_cosmic_shortcut() {
  local cosmic_dir="$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1"
  local cosmic_file="$cosmic_dir/custom"
  [[ -d "$cosmic_dir" && -f "$cosmic_file" ]] || return 0

  echo "==> Configuring optional COSMIC shortcut (Super + V)..."
  cp "$cosmic_file" "$cosmic_file.bak"
  "$INSTALL_DIR/bin/clipora-shortcuts" --open "Super+V" || {
    echo "Warning: Could not update COSMIC shortcuts (check permissions on $cosmic_file)." >&2
  }
}

if [[ "$WITH_SHORTCUT" == "true" ]]; then
  configure_cosmic_shortcut
elif [[ -t 0 && -d "$HOME/.config/cosmic/com.system76.CosmicSettings.Shortcuts/v1" ]]; then
  read -r -p "==> Configure optional Super + V shortcut in COSMIC now? [y/N] " reply || true
  if [[ "$reply" =~ ^[Yy]$ ]]; then
    configure_cosmic_shortcut
  else
    echo "==> Skipping global shortcut configuration. You can set any shortcut in Clipora Settings -> Keyboard & Shortcuts or COSMIC Settings."
  fi
else
  echo "==> Skipping global shortcut configuration (pass --with-shortcut to set Super + V, or configure it in Settings)."
fi

# 6. Start / Restart background daemon (without opening the overlay)
if [[ "$NO_START" != "true" ]]; then
  echo "==> Starting Clipora daemon..."
  "$INSTALL_DIR/bin/clipora" kill >/dev/null 2>&1 || true
  setsid "$INSTALL_DIR/bin/clipora" --daemon >/dev/null 2>&1 </dev/null &

  DAEMON_RUNNING=false
  for _ in {1..30}; do
    if "$INSTALL_DIR/bin/clipora" status >/dev/null 2>&1; then
      DAEMON_RUNNING=true
      break
    fi
    sleep 0.1
  done

  if [[ "$DAEMON_RUNNING" == "true" ]]; then
    echo "==> Clipora daemon started successfully."
    echo "==> Installation complete!"
  else
    echo "Warning: Clipora daemon failed to start in the background." >&2
    echo "Run 'clipora --daemon' in your terminal to see error logs and diagnostics." >&2
    echo "==> Installation finished with warnings."
  fi
else
  echo "==> Installation complete! (Daemon startup skipped due to --no-start)"
fi

echo "Run 'clipora toggle' (or bind it to your preferred shortcut) to open."
