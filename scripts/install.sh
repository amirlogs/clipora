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
VERSION="latest"
FRONTEND="auto"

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
    --version) VERSION="${2:-latest}"; shift 2 ;;
    --frontend) FRONTEND="${2:-auto}"; shift 2 ;;
    --frontend=*) FRONTEND="${1#*=}"; shift ;;
    -h|--help)
      cat <<'EOF'
Usage: install.sh [OPTIONS]

Options:
<<<<<<< HEAD
  --frontend <auto|quickshell|gnome>  Select frontend (default: auto)
  --from-release                      Download and install latest GitHub release archive
  --version <tag>                     Install a specific release tag (default: latest)
  --with-shortcut                     Optionally configure Super + V in COSMIC shortcuts
  --no-start                          Do not start daemon after install (quickshell only)
  -h, --help                          Show this help message
=======
  --from-release    Download and install the latest GitHub release archive
  --version <tag>   Install a specific release tag (default: latest)
  --with-shortcut   Optionally configure Super + V in COSMIC custom shortcuts
  --with-ocr        Install optional Screen OCR tools (tesseract, grim, slurp)
  --skip-ocr        Skip installing optional Screen OCR tools without prompting
  --no-start        Do not start/restart the background daemon after install
  -h, --help        Show this help message
>>>>>>> main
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
<<<<<<< HEAD
echo "==> Installing Clipora for $CURRENT_DESKTOP (Frontend: $SELECTED_FRONTEND)..."
=======
echo "==> Installing Clipora for $CURRENT_DESKTOP..."

# Verify Wayland environment
if [[ -z "${WAYLAND_DISPLAY:-}" ]]; then
  echo "Warning: WAYLAND_DISPLAY is not set. Clipora is built for Wayland compositors." >&2
fi

if [[ "$CURRENT_DESKTOP" =~ GNOME|Mutter ]]; then
  echo "Notice: GNOME / Mutter does not support the wlr-layer-shell protocol by default." >&2
  echo "        Clipora requires a layer-shell extension (such as gnome-shell-extension-wlr-layer-shell) on GNOME." >&2
fi

# Check required dependencies
MISSING_REQ=()
if ! command -v quickshell >/dev/null 2>&1; then
  MISSING_REQ+=("quickshell  (Wayland UI runtime - https://quickshell.outfoxxed.me/)")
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

install_optional_ocr() {
  if command -v dnf >/dev/null 2>&1; then
    echo "==> Installing optional OCR packages via dnf..."
    sudo dnf install -y tesseract tesseract-langpack-eng grim slurp || return 1
  elif command -v pacman >/dev/null 2>&1; then
    echo "==> Installing optional OCR packages via pacman..."
    sudo pacman -S --needed --noconfirm tesseract tesseract-data-eng grim slurp || return 1
  elif command -v apt-get >/dev/null 2>&1; then
    echo "==> Installing optional OCR packages via apt-get..."
    sudo apt-get update && sudo apt-get install -y tesseract-ocr tesseract-ocr-eng grim slurp || return 1
  else
    return 1
  fi
}

if ! command -v tesseract >/dev/null 2>&1 || ! command -v grim >/dev/null 2>&1 || ! command -v slurp >/dev/null 2>&1; then
  if [[ "$SKIP_OCR" == "true" ]]; then
    echo "Notice: Skipping optional Screen OCR tools (tesseract, grim, slurp)." >&2
  elif [[ "$WITH_OCR" == "true" ]]; then
    install_optional_ocr || echo "Warning: Could not install OCR tools; screen-region OCR will remain disabled." >&2
  elif [[ -t 0 ]]; then
    read -r -p "==> Install optional Screen OCR tools (tesseract, grim, slurp)? [y/N] " ocr_reply || true
    if [[ "$ocr_reply" =~ ^[Yy]$ ]]; then
      install_optional_ocr || echo "Warning: Could not install OCR tools; screen-region OCR will remain disabled." >&2
    else
      echo "Notice: Skipping optional Screen OCR tools. Screen-region OCR will be unavailable until installed." >&2
    fi
  else
    echo "Notice: 'tesseract', 'grim', or 'slurp' not installed (pass --with-ocr to install). Screen-region OCR will be unavailable until installed." >&2
  fi
fi
>>>>>>> main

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
  echo "==> Setting up Clipora GNOME Shell extension..."
  
  # Ensure shared modules are built
  if [[ -x "$INSTALL_DIR/scripts/build-gnome-extension.sh" ]]; then
    "$INSTALL_DIR/scripts/build-gnome-extension.sh" 2>/dev/null || true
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

  # Also install clipora CLI binary for convenience
  mkdir -p "$HOME/.local/bin"
  chmod +x "$INSTALL_DIR/bin/clipora" "$INSTALL_DIR/bin/clipora-"* 2>/dev/null || true
  ln -sf "$INSTALL_DIR/bin/clipora" "$HOME/.local/bin/clipora"

  echo ""
  echo "======================================================================"
  echo "GNOME extension files installed successfully."
  echo ""
  echo "IMPORTANT:"
  echo "GNOME Shell on Wayland does not automatically discover"
  echo "newly installed extensions in the current session."
  echo ""
  echo "Next steps:"
  echo "1. Save your work."
  echo "2. Log out and log back in."
  echo "3. Run:"
  echo "   gnome-extensions enable clipora@amirlogs.github.io"
  echo "4. Verify:"
  echo "   gnome-extensions info clipora@amirlogs.github.io"
  echo "5. Press Super+V to open Clipora."
  echo "======================================================================"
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
