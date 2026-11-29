#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_DIR="$SCRIPT_DIR/gnome-extension/clipora@amirlogs.github.io"
CORE_DIR="$EXT_DIR/core"

echo "==> Building GNOME Shell extension shared modules..."
mkdir -p "$CORE_DIR"

# 1. Transform ClipboardHistory.js into ESM module
cat "$SCRIPT_DIR/ClipboardHistory.js" > "$CORE_DIR/ClipboardHistory.js"
cat <<'EOF' >> "$CORE_DIR/ClipboardHistory.js"

// ESM Exports for GNOME Shell 45+
export {
  SCHEMA_VERSION,
  normalizeEntry,
  entryKey,
  parseHistory,
  addEntry,
  updateEntry,
  removeEntryById,
  removeEntryAt,
  restoreEntry,
  setPinned,
  applyLimit,
  clearHistory,
  serialize,
  parseEntryJson,
  searchableText,
  previewText,
  imagePreviewText,
  filePaths,
  fileEntryText,
  fullText,
  displayRows,
  formatBytes,
  highlightText,
  pruneByAge,
  countOlderThanHours,
  pruneBeforeDate,
  pruneInRange
};
EOF

# 2. Transform SettingsStore.js into ESM module
cat "$SCRIPT_DIR/SettingsStore.js" > "$CORE_DIR/SettingsStore.js"
cat <<'EOF' >> "$CORE_DIR/SettingsStore.js"

// ESM Exports for GNOME Shell 45+
export {
  defaultSettings,
  parseSettings,
  serializeSettings,
  matchesSettingSearch
};
EOF

# 3. Compile schemas if present
if [[ -d "$EXT_DIR/schemas" ]] && command -v glib-compile-schemas >/dev/null 2>&1; then
  echo "==> Compiling GSettings schemas..."
  glib-compile-schemas "$EXT_DIR/schemas"
fi

echo "==> GNOME Shell extension build complete in: $EXT_DIR"
