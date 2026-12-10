const test = require("node:test")
const assert = require("node:assert/strict")
const S = require("../SettingsStore.js")

test("parseSettings handles invalid JSON and clamps invalid numbers safely", () => {
  const fallback = S.parseSettings("{bad json")
  assert.deepEqual(fallback, S.defaultSettings())

  const clamped = S.parseSettings(JSON.stringify({
    general: { defaultTab: "bogus", closeOnCopy: false },
    clipboard: { historyLimit: -5, autoCleanupHours: -10 },
    appearance: { backgroundOpacity: 0.1, cornerRadius: 99 },
    editor: { vimMode: true, normalCursorStyle: "underline", insertCursorStyle: "block", cursorStyle: "line", fontSize: 50 }
  }))
  assert.equal(clamped.general.defaultTab, "all")
  assert.equal(clamped.general.closeOnCopy, false)
  assert.equal(clamped.clipboard.historyLimit, -1)
  assert.equal(clamped.clipboard.autoCleanupHours, 0)
  assert.equal(clamped.appearance.backgroundOpacity, 0.50)
  assert.equal(clamped.appearance.cornerRadius, 24)
  assert.equal(clamped.editor.vimMode, true)
  assert.equal(clamped.editor.normalCursorStyle, "underline")
  assert.equal(clamped.editor.insertCursorStyle, "block")
  assert.equal(clamped.editor.cursorStyle, "line")
  assert.equal(clamped.editor.fontSize, 24)
})

test("serializeSettings round-trips valid settings", () => {
  const s = S.defaultSettings()
  s.editor.vimMode = true
  s.editor.normalCursorStyle = "line"
  s.editor.insertCursorStyle = "underline"
  s.ocr.languages = "eng"
  const round = S.parseSettings(S.serializeSettings(s))
  assert.deepEqual(round, s)
})

test("cursor styles default to block for normal and line for insert with fallback", () => {
  const def = S.defaultSettings()
  assert.equal(def.editor.normalCursorStyle, "block")
  assert.equal(def.editor.insertCursorStyle, "line")

  const invalid = S.parseSettings({
    editor: { normalCursorStyle: "invalid_shape", insertCursorStyle: "bad_cursor" }
  })
  assert.equal(invalid.editor.normalCursorStyle, "block")
  assert.equal(invalid.editor.insertCursorStyle, "line")
})

test("autoPaste defaults to false and validates boolean", () => {
  const def = S.defaultSettings()
  assert.equal(def.general.autoPaste, false)

  const parsed = S.parseSettings(JSON.stringify({
    general: { autoPaste: true }
  }))
  assert.equal(parsed.general.autoPaste, true)

  const invalid = S.parseSettings(JSON.stringify({
    general: { autoPaste: "not-a-boolean" }
  }))
  assert.equal(invalid.general.autoPaste, false)
})

test("appearance theme, accent, and scrimOpacity validate and clamp properly", () => {
  const T = require("../ThemeDefinitions.js")
  const def = S.defaultSettings()
  assert.equal(def.appearance.theme, "oled")
  assert.equal(def.appearance.accentColor, "default")
  assert.equal(def.appearance.scrimOpacity, 0.45)

  const custom = S.parseSettings({
    appearance: {
      theme: "nord",
      accentColor: "teal",
      backgroundOpacity: 0.85,
      scrimOpacity: 0.60,
      cornerRadius: 18
    }
  })
  assert.equal(custom.appearance.theme, "nord")
  assert.equal(custom.appearance.accentColor, "teal")
  assert.equal(custom.appearance.backgroundOpacity, 0.85)
  assert.equal(custom.appearance.scrimOpacity, 0.60)
  assert.equal(custom.appearance.cornerRadius, 18)

  const resolved = T.resolveColors(custom.appearance, true, "#123456")
  assert.equal(resolved.name, "Nord Frost")
  assert.equal(resolved.accent, "#88c0d0")
  assert.equal(resolved.background, "#242933")

  // Catppuccin with default accent
  const cat = T.resolveColors({ theme: "catppuccin", accentColor: "default" }, true, "")
  assert.equal(cat.accent, "#cba6f7")
})

test("windowWidth, windowHeight, and showEditorPane validate, clamp, and round-trip safely", () => {
  const def = S.defaultSettings()
  assert.equal(def.appearance.windowWidth, 875)
  assert.equal(def.appearance.windowHeight, 600)
  assert.equal(def.appearance.showEditorPane, true)

  const lowClamped = S.parseSettings({
    appearance: {
      windowWidth: 100,
      windowHeight: 50,
      showEditorPane: "not-a-bool"
    }
  })
  assert.equal(lowClamped.appearance.windowWidth, 440)
  assert.equal(lowClamped.appearance.windowHeight, 340)
  assert.equal(lowClamped.appearance.showEditorPane, true)

  const highClamped = S.parseSettings({
    appearance: {
      windowWidth: 5000,
      windowHeight: 3000,
      showEditorPane: false
    }
  })
  assert.equal(highClamped.appearance.windowWidth, 1400)
  assert.equal(highClamped.appearance.windowHeight, 1000)
  assert.equal(highClamped.appearance.showEditorPane, false)

  const roundTrip = S.parseSettings(S.serializeSettings(highClamped))
  assert.deepEqual(roundTrip, highClamped)
})

test("resetCategory resets only the requested category while preserving other settings", () => {
  const custom = S.parseSettings({
    general: { defaultTab: "pinned", closeOnCopy: false },
    editor: { vimMode: true, fontSize: 18 },
    appearance: {
      theme: "nord",
      accentColor: "teal",
      cornerRadius: 24,
      windowWidth: 1100,
      windowHeight: 720,
      showEditorPane: false
    }
  })

  // Resetting appearance resets theme/accent/cornerRadius, but preserves layout & editor
  const afterAppearance = S.resetCategory(custom, "appearance")
  assert.equal(afterAppearance.appearance.theme, "oled")
  assert.equal(afterAppearance.appearance.accentColor, "default")
  assert.equal(afterAppearance.appearance.cornerRadius, 12)
  assert.equal(afterAppearance.appearance.windowWidth, 1100)
  assert.equal(afterAppearance.appearance.windowHeight, 720)
  assert.equal(afterAppearance.appearance.showEditorPane, false)
  assert.equal(afterAppearance.appearance.paneMode, "list")
  assert.equal(afterAppearance.editor.vimMode, true)

  // Resetting layout resets windowWidth/windowHeight/showEditorPane/paneMode, but preserves theme
  const afterLayout = S.resetCategory(custom, "layout")
  assert.equal(afterLayout.appearance.windowWidth, 875)
  assert.equal(afterLayout.appearance.windowHeight, 600)
  assert.equal(afterLayout.appearance.showEditorPane, true)
  assert.equal(afterLayout.appearance.paneMode, "split")
  assert.equal(afterLayout.appearance.theme, "nord")
  assert.equal(afterLayout.general.defaultTab, "pinned")
})

test("paneMode supports split, switch, and list modes and syncs showEditorPane", () => {
  const sw = S.parseSettings({ appearance: { paneMode: "switch" } })
  assert.equal(sw.appearance.paneMode, "switch")
  assert.equal(sw.appearance.showEditorPane, true)

  const legacyList = S.parseSettings({ appearance: { showEditorPane: false } })
  assert.equal(legacyList.appearance.paneMode, "list")
  assert.equal(legacyList.appearance.showEditorPane, false)
})

test("windowPosition validates center and 4 corners with safe fallback", () => {
  assert.equal(S.defaultSettings().appearance.windowPosition, "center")
  for (const pos of ["center", "top-left", "top-right", "bottom-left", "bottom-right"]) {
    assert.equal(S.parseSettings({ appearance: { windowPosition: pos } }).appearance.windowPosition, pos)
  }
  assert.equal(S.parseSettings({ appearance: { windowPosition: "invalid-pos" } }).appearance.windowPosition, "center")
  const reset = S.resetCategory({ appearance: { windowPosition: "bottom-right" } }, "layout")
  assert.equal(reset.appearance.windowPosition, "center")
})

