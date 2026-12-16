// Pure-JS settings store with validation, safe defaults, migration, and search.

function defaultSettings() {
  return {
    version: 1,
    general: {
      defaultTab: "all",           // "all" | "pinned"
      closeOnCopy: true,
      autoPaste: false
    },
    editor: {
      vimMode: false,
      jkExit: true,
      normalCursorStyle: "block",  // "block" | "line" | "underline"
      insertCursorStyle: "line",   // "line" | "block" | "underline"
      cursorStyle: "auto",         // "auto" | "line" | "block"
      fontSize: 14                 // 12 | 14 | 16 | 18
    },
    navigation: {
      wrapSelection: true
    },
    clipboard: {
      historyLimit: 500,           // 100 | 250 | 500 | 1000 | -1 (unlimited) | custom
      autoCleanupHours: 0          // 0 (never) | 24 | 168 | 720 | 2160
    },
    ocr: {
      enabled: true,
      languages: "eng"
    },
    appearance: {
      theme: "oled",               // "system" | "dark" | "oled" | "light" | "catppuccin" | "nord" | "dracula"
      accentColor: "default",      // "default" | "purple" | "blue" | "teal" | "green" | "amber" | "coral"
      backgroundOpacity: 0.94,     // 0.50 .. 1.0
      scrimOpacity: 0.45,          // 0.0 .. 0.85
      cornerRadius: 12,            // 0 | 6 | 12 | 18 | 24
      windowWidth: 875,            // 440 .. 1400
      windowHeight: 600,           // 340 .. 1000
      windowPosition: "center",    // "center" | "top-left" | "top-right" | "bottom-left" | "bottom-right"
      showEditorPane: true,        // show/hide right-side preview & editor pane
      paneMode: "split"            // "split" | "switch" | "list"
    }
  }
}

function clampOpacity(v, min, max, defaultVal) {
  var n = Number(v)
  var lo = typeof min === "number" ? min : 0.50
  var hi = typeof max === "number" ? max : 1.0
  var def = typeof defaultVal === "number" ? defaultVal : 0.94
  if (!isFinite(n)) return def
  return Math.max(lo, Math.min(hi, Math.round(n * 100) / 100))
}

function validateLimit(v) {
  var n = Number(v)
  if (!isFinite(n)) return 500
  if (n < 0) return -1
  return Math.max(10, Math.min(10000, Math.floor(n)))
}

function validateCleanupHours(v) {
  var n = Number(v)
  if (!isFinite(n) || n <= 0) return 0
  return Math.floor(n)
}

function parseSettings(raw) {
  var d = defaultSettings()
  if (!raw) return d
  try {
    var obj = typeof raw === "string" ? JSON.parse(raw) : raw
    if (!obj || typeof obj !== "object") return d

    if (obj.general && typeof obj.general === "object") {
      if (obj.general.defaultTab === "all" || obj.general.defaultTab === "pinned") {
        d.general.defaultTab = obj.general.defaultTab
      }
      if (typeof obj.general.closeOnCopy === "boolean") d.general.closeOnCopy = obj.general.closeOnCopy
      if (typeof obj.general.autoPaste === "boolean") d.general.autoPaste = obj.general.autoPaste
    }
    if (obj.editor && typeof obj.editor === "object") {
      if (typeof obj.editor.vimMode === "boolean") d.editor.vimMode = obj.editor.vimMode
      if (typeof obj.editor.jkExit === "boolean") d.editor.jkExit = obj.editor.jkExit
      if (obj.editor.normalCursorStyle === "block" || obj.editor.normalCursorStyle === "line" || obj.editor.normalCursorStyle === "underline") {
        d.editor.normalCursorStyle = obj.editor.normalCursorStyle
      }
      if (obj.editor.insertCursorStyle === "block" || obj.editor.insertCursorStyle === "line" || obj.editor.insertCursorStyle === "underline") {
        d.editor.insertCursorStyle = obj.editor.insertCursorStyle
      }
      if (obj.editor.cursorStyle === "auto" || obj.editor.cursorStyle === "line" || obj.editor.cursorStyle === "block") {
        d.editor.cursorStyle = obj.editor.cursorStyle
      }
      if (obj.editor.fontSize !== undefined) {
        var fs = Number(obj.editor.fontSize)
        if (isFinite(fs)) d.editor.fontSize = Math.max(10, Math.min(24, Math.floor(fs)))
      }
    }
    if (obj.navigation && typeof obj.navigation === "object") {
      if (typeof obj.navigation.wrapSelection === "boolean") d.navigation.wrapSelection = obj.navigation.wrapSelection
    }
    if (obj.clipboard && typeof obj.clipboard === "object") {
      if (obj.clipboard.historyLimit !== undefined) d.clipboard.historyLimit = validateLimit(obj.clipboard.historyLimit)
      if (obj.clipboard.autoCleanupHours !== undefined) d.clipboard.autoCleanupHours = validateCleanupHours(obj.clipboard.autoCleanupHours)
    }
    if (obj.ocr && typeof obj.ocr === "object") {
      if (typeof obj.ocr.enabled === "boolean") d.ocr.enabled = obj.ocr.enabled
      if (typeof obj.ocr.languages === "string" && obj.ocr.languages.trim().length > 0) {
        var langs = obj.ocr.languages.trim()
        d.ocr.languages = (langs === "amh" || langs === "eng+amh") ? "eng" : langs
      }
    }
    if (obj.appearance && typeof obj.appearance === "object") {
      var validThemes = ["system", "dark", "oled", "light", "catppuccin", "nord", "dracula"]
      if (typeof obj.appearance.theme === "string" && validThemes.indexOf(obj.appearance.theme.toLowerCase()) >= 0) {
        d.appearance.theme = obj.appearance.theme.toLowerCase()
      }
      var validAccents = ["default", "purple", "blue", "teal", "green", "amber", "coral"]
      if (typeof obj.appearance.accentColor === "string" && validAccents.indexOf(obj.appearance.accentColor.toLowerCase()) >= 0) {
        d.appearance.accentColor = obj.appearance.accentColor.toLowerCase()
      }
      if (obj.appearance.backgroundOpacity !== undefined) {
        d.appearance.backgroundOpacity = clampOpacity(obj.appearance.backgroundOpacity, 0.50, 1.0, 0.94)
      }
      if (obj.appearance.scrimOpacity !== undefined) {
        d.appearance.scrimOpacity = clampOpacity(obj.appearance.scrimOpacity, 0.0, 0.85, 0.45)
      }
      if (obj.appearance.cornerRadius !== undefined) {
        var cr = Number(obj.appearance.cornerRadius)
        if (isFinite(cr)) d.appearance.cornerRadius = Math.max(0, Math.min(24, Math.floor(cr)))
      }
      if (obj.appearance.windowWidth !== undefined) {
        var ww = Number(obj.appearance.windowWidth)
        if (isFinite(ww)) d.appearance.windowWidth = Math.max(440, Math.min(1400, Math.floor(ww)))
      }
      if (obj.appearance.windowHeight !== undefined) {
        var wh = Number(obj.appearance.windowHeight)
        if (isFinite(wh)) d.appearance.windowHeight = Math.max(340, Math.min(1000, Math.floor(wh)))
      }
      var validPositions = ["center", "top-left", "top-right", "bottom-left", "bottom-right"]
      if (typeof obj.appearance.windowPosition === "string" && validPositions.indexOf(obj.appearance.windowPosition) >= 0) {
        d.appearance.windowPosition = obj.appearance.windowPosition
      }
      if (obj.appearance.paneMode === "split" || obj.appearance.paneMode === "switch" || obj.appearance.paneMode === "list") {
        d.appearance.paneMode = obj.appearance.paneMode
        d.appearance.showEditorPane = (obj.appearance.paneMode !== "list")
      } else if (typeof obj.appearance.showEditorPane === "boolean") {
        d.appearance.showEditorPane = obj.appearance.showEditorPane
        d.appearance.paneMode = obj.appearance.showEditorPane ? "split" : "list"
      }
    }
    return d
  } catch (e) {
    return d
  }
}

function serializeSettings(settings) {
  return JSON.stringify(parseSettings(settings), null, 2) + "\n"
}

function resetCategory(settings, category) {
  var next = parseSettings(settings)
  var def = defaultSettings()
  if (category === "general") {
    next.general = def.general
  } else if (category === "editor") {
    next.editor = def.editor
  } else if (category === "navigation") {
    next.navigation = def.navigation
  } else if (category === "clipboard") {
    next.clipboard = def.clipboard
  } else if (category === "ocr") {
    next.ocr = def.ocr
  } else if (category === "appearance") {
    next.appearance.theme = def.appearance.theme
    next.appearance.accentColor = def.appearance.accentColor
    next.appearance.backgroundOpacity = def.appearance.backgroundOpacity
    next.appearance.scrimOpacity = def.appearance.scrimOpacity
    next.appearance.cornerRadius = def.appearance.cornerRadius
  } else if (category === "layout") {
    next.appearance.windowWidth = def.appearance.windowWidth
    next.appearance.windowHeight = def.appearance.windowHeight
    next.appearance.windowPosition = def.appearance.windowPosition
    next.appearance.showEditorPane = def.appearance.showEditorPane
    next.appearance.paneMode = def.appearance.paneMode
  }
  return next
}

function matchesSettingSearch(title, description, query) {
  var q = String(query || "").trim().toLowerCase()
  if (!q) return true
  return String(title || "").toLowerCase().indexOf(q) >= 0 ||
    String(description || "").toLowerCase().indexOf(q) >= 0
}

if (typeof module !== "undefined") {
  module.exports = {
    defaultSettings: defaultSettings,
    parseSettings: parseSettings,
    serializeSettings: serializeSettings,
    resetCategory: resetCategory,
    matchesSettingSearch: matchesSettingSearch
  }
}

// ESM Exports for GJS / GNOME 45+
export {
  defaultSettings,
  parseSettings,
  serializeSettings,
  resetCategory,
  matchesSettingSearch
};
