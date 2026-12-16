#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
EXT_DIR="$SCRIPT_DIR/gnome-extension/clipora@amirlogs.github.io"
EXT_CORE="$EXT_DIR/core"

echo "==> Building GNOME shared ESM modules..."
mkdir -p "$EXT_CORE"

build_esm_module() {
  local src="$1"
  local name="$2"
  local exports_block="$3"

  cat "$SCRIPT_DIR/$src" > "$EXT_CORE/$name"
  printf '\n// ESM Exports for GJS / GNOME 45+\nexport {\n%s\n};\n' "$exports_block" >> "$EXT_CORE/$name"
}

build_esm_module "ClipboardHistory.js" "ClipboardHistory.js" "  SCHEMA_VERSION,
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
  pruneInRange"

build_esm_module "SettingsStore.js" "SettingsStore.js" "  defaultSettings,
  parseSettings,
  serializeSettings,
  resetCategory,
  matchesSettingSearch"

build_esm_module "EditorEngine.js" "EditorEngine.js" "  createState,
  hasSelection,
  selectionRange,
  selectedText,
  cursorLineCol,
  commitTransaction,
  setCursor,
  setSelection,
  moveLeft,
  moveRight,
  moveWordLeft,
  moveWordRight,
  moveLineStart,
  moveLineEnd,
  moveUp,
  moveDown,
  moveDocStart,
  moveDocEnd,
  selectAll,
  insertText,
  deleteBackward,
  deleteForward,
  canUndo,
  canRedo,
  undo,
  redo,
  findMatches,
  setSearch,
  nextMatch"

build_esm_module "VimEngine.js" "VimEngine.js" "  createVimState,
  resetVimState,
  handleKey"

build_esm_module "Keybindings.js" "Keybindings.js" "  defaultConfig,
  normalizeCombo,
  parseConfig,
  serializeConfig,
  matchAction,
  detectConflicts,
  setBinding,
  qtEventToCombo"

build_esm_module "ThemeDefinitions.js" "ThemeDefinitions.js" "  PALETTES,
  ACCENTS,
  THEME_OPTIONS,
  ACCENT_OPTIONS,
  resolvePalette,
  resolveAccent,
  resolveColors"

# Compile schemas if present
if [[ -d "$EXT_DIR/schemas" ]] && command -v glib-compile-schemas >/dev/null 2>&1; then
  echo "==> Compiling GSettings schemas..."
  glib-compile-schemas "$EXT_DIR/schemas"
fi

echo "==> GNOME shared ESM modules and extension build complete."
