# Recon & Architecture Plan: GNOME Shell Extension Frontend

## 1. Pure Logic vs QML/Qt Specific JavaScript Files

Every `.js` file in the repository was analyzed for Qt/QML-specific directives (`.pragma library`, `.import`, `Qt.*`, and QML type bindings):

| File | Status | Notes & Line References |
|---|---|---|
| [`ClipboardHistory.js`](../ClipboardHistory.js) | **100% Pure Logic** | Zero Qt/QML dependencies. Functions take plain JS arrays/objects/primitives. Node CommonJS exports at [lines 618–648](../ClipboardHistory.js#L618-L648). |
| [`SettingsStore.js`](../SettingsStore.js) | **100% Pure Logic** | Zero Qt/QML dependencies. Schema definition, defaults, clamping, validation at [lines 1–110](../SettingsStore.js#L1-L110). Node CommonJS exports at [lines 104–110](../SettingsStore.js#L104-L110). |
| [`EditorEngine.js`](../EditorEngine.js) | **100% Pure Logic** | Zero Qt/QML dependencies. Pure string and buffer cursor manipulation, undo/redo stack at [lines 1–320](../EditorEngine.js#L1-L320). Node exports at [lines 310–320](../EditorEngine.js#L310-L320). |
| [`VimEngine.js`](../VimEngine.js) | **100% Pure Logic** | Zero Qt/QML dependencies. Explicitly designed to avoid QML directives (see comment at [line 3](../VimEngine.js#L3)). Node exports at [lines 790–800](../VimEngine.js#L790-L800). |
| [`Keybindings.js`](../Keybindings.js) | **100% Pure Logic** | Accepts `qtKeyCodes` map as an optional argument rather than importing `Qt.*` directly ([lines 150–210](../Keybindings.js#L150-L210)). Node exports at [lines 260–270](../Keybindings.js#L260-L270). |
| [`ThemeDefinitions.js`](../ThemeDefinitions.js) | **100% Pure Logic** | Pure color math and palette definition objects at [lines 1–145](../ThemeDefinitions.js#L1-L145). Node exports at [lines 135–145](../ThemeDefinitions.js#L135-L145). |
| [`Commons/Numbers.js`](../Commons/Numbers.js) | **100% Pure Logic** | Numeric and byte formatting at [lines 1–50](../Commons/Numbers.js#L1-L50). |
| [`Commons/Plural.js`](../Commons/Plural.js) | **100% Pure Logic** | CLDR pluralization rule tables at [lines 1–80](../Commons/Plural.js#L1-L80). |
| [`Commons/BorderGeometry.js`](../Commons/BorderGeometry.js) | **Qt/QML Specific** | Contains `.pragma library` at [line 1](../Commons/BorderGeometry.js#L1) and `Qt.rgba()` calls at [lines 23–24](../Commons/BorderGeometry.js#L23-L24). (Only used for Quickshell border rendering). |

**Conclusion**: The core business logic (`ClipboardHistory.js` and `SettingsStore.js`) is already decoupled from Qt/QML and can be directly shared with GJS / GNOME Shell.

---

## 2. Test Import Mechanism

The unit test suite in `tests/` runs under native Node.js (`node --test tests/*.test.js`):
- All test files use **CommonJS `require()`**:
  - `tests/history.test.js`: `const H = require("../ClipboardHistory.js")` at [line 5](../tests/history.test.js#L5)
  - `tests/settings.test.js`: `const SettingsStore = require("../SettingsStore.js")` at [line 5](../tests/settings.test.js#L5)
  - `tests/editor.test.js`: `const E = require("../EditorEngine.js")` at [line 5](../tests/editor.test.js#L5)
  - `tests/vim.test.js`: `const V = require("../VimEngine.js")` at [line 5](../tests/vim.test.js#L5)
  - `tests/keybindings.test.js`: `const K = require("../Keybindings.js")` at [line 5](../tests/keybindings.test.js#L5)
- In the Quickshell frontend, QML imports them using QML's script import:
  - `Clipboard.qml`: `import "ClipboardHistory.js" as ClipboardHistory` at [line 8](../Clipboard.qml#L8)
- For the GNOME Shell extension (which uses ES modules `import ... from ...` in GNOME 45+), we can either:
  - Keep the files in place and generate an ESM export wrapper in `scripts/build-gnome-extension.sh`, or
  - Extract universal ESM/CJS exports.

---

## 3. History & Settings Storage Specifications

### History Storage
- **File Path**: `${XDG_STATE_HOME:-$HOME/.local/state}/clipora/clipboard-history.json` (defined in `Clipboard.qml` at [line 59](../Clipboard.qml#L59) and `capture.sh` at [line 22](../capture.sh#L22)).
- **Images Directory**: `${XDG_STATE_HOME:-$HOME/.local/state}/clipora/clipboard-images/` (defined in `capture.sh` at [line 23](../capture.sh#L23)).
- **Format**: Human-readable JSON (`JSON.stringify(..., null, 2)`).
- **Schema Version**: `SCHEMA_VERSION = 1` (defined in `ClipboardHistory.js` at [line 3](../ClipboardHistory.js#L3)). Can be a raw array `[...]` or versioned object `{"version": 1, "entries": [...]}` (handled in `parseHistory()` at [lines 140–187](../ClipboardHistory.js#L140-L187)).
- **Text Entry Schema**:
  ```json
  {
    "id": "e_1764158400000_1234",
    "type": "text",
    "text": "Copied string contents",
    "source": "clipboard",
    "hash": "sha256-hex-hash",
    "pinned": false,
    "createdAt": "2026-11-29T08:00:00.000Z",
    "updatedAt": "2026-11-29T08:00:00.000Z",
    "lastUsedAt": "2026-11-29T08:00:00.000Z"
  }
  ```

### Settings Storage
- **File Path**: `${XDG_CONFIG_HOME:-$HOME/.config}/clipora/settings.json` (defined in `Clipboard.qml` at [line 78](../Clipboard.qml#L78) and `SettingsStore.js` at [lines 1–50](../SettingsStore.js#L1-L50)).
- **Schema**:
  ```json
  {
    "general": {
      "defaultTab": "all",
      "closeOnCopy": false,
      "autoPaste": false
    },
    "clipboard": {
      "historyLimit": 100,
      "autoCleanupHours": 0
    },
    "editor": {
      "vimMode": false,
      "fontSize": 14,
      "normalCursorStyle": "block",
      "insertCursorStyle": "line"
    },
    "appearance": {
      "theme": "dark",
      "accent": "default",
      "cardOpacity": 0.96,
      "scrimOpacity": 0.45
    },
    "ocr": {
      "enabled": true,
      "languages": "eng"
    }
  }
  ```

---

## 4. Clipboard Capture & Password Manager Suppression

In the existing Quickshell daemon:
- **Watching**: In `Clipboard.qml` [lines 1350–1365](../Clipboard.qml#L1350-L1365), Quickshell spawns background processes:
  - `wl-paste --watch <capture.sh> text`
  - `wl-paste --watch <capture.sh> image/png`
- **Password Manager Filtering**: In `capture.sh` [lines 29–33](../capture.sh#L29-L33):
  ```bash
  types=$(timeout 2s wl-paste --list-types 2>/dev/null || true)
  if [[ ${CLIPBOARD_STATE:-} == "sensitive" ]] || grep -qx 'x-kde-passwordManagerHint' <<<"$types"; then
    exit 0
  fi
  ```
- **Self-Write Suppression**: In `capture.sh` [lines 47–65](../capture.sh#L47-L65), it checks `${XDG_STATE_HOME}/clipora/clipboard-self-write.json` so updates made from within the Clipora UI do not trigger duplicate capture events.

### GNOME Equivalent:
In GNOME Shell:
- GNOME Shell has direct access to `St.Clipboard.get_default()`, `Meta.Selection`, and `Meta.SelectionType.SELECTION_CLIPBOARD`.
- Connect to `owner-changed` signal on `global.display.get_selection()` or `Meta.Selection`.
- Inspect available MIME types via `Meta.Selection.get_mimetypes()`. If `x-kde-passwordManagerHint` is present, ignore the clipboard change immediately.

---

## 5. Desktop Detection in Installer

In [`scripts/install.sh`](../scripts/install.sh):
- Desktop is detected at [line 37](../scripts/install.sh#L37):
  ```bash
  CURRENT_DESKTOP="${XDG_CURRENT_DESKTOP:-Wayland}"
  ```
- In [`bin/clipora`](../bin/clipora) at [lines 105–135](../bin/clipora#L105-L135), `install-shortcut` detects:
  - `COSMIC`: writes to `com.system76.CosmicSettings.Shortcuts`
  - `GNOME`: configures `org.gnome.settings-daemon.plugins.media-keys.custom-keybindings` via `gsettings`
  - `Sway`: prints `bindsym $mod+v exec clipora toggle`
  - `Hyprland`: prints `bind = SUPER, V, exec, clipora toggle`

---

## 6. Smallest GNOME MVP Scope

The smallest functional GNOME MVP will reuse:
1. **Shared History Store**: Read and write the identical `~/.local/state/clipora/clipboard-history.json` file.
2. **Shared History Engine**: Direct reuse of `ClipboardHistory.js` (`normalizeEntry`, `addEntry`, `applyLimit`, `parseHistory`, `serialize`, `setPinned`, `removeEntryById`, `displayRows`).
3. **Password-Manager Protection**: Check `x-kde-passwordManagerHint` before adding to history.
4. **Shell Extension UI (Phase 5)**:
   - Panel indicator with quick popup menu or modal dialog.
   - Global shortcut (`Super+V`).
   - Fuzzy search filter across entries.
   - Selecting an item copies it to the clipboard (`St.Clipboard.set_text()`) and closes popup.
5. **No External Network Dependencies**: 100% local, no telemetry, no secrets.

---

## Phase 1 Acceptance Status
- **Status**: Complete & Ready for Review.
- **Verification**: All file locations, line numbers, and storage formats verified against commit `feat/gnome-extension`.
