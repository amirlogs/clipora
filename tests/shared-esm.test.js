"use strict"

const test = require("node:test")
const assert = require("node:assert/strict")
const path = require("node:path")
const fs = require("node:fs")

const extCore = path.join(__dirname, "../gnome-extension/clipora@amirlogs.github.io/core")

test("GNOME extension build exports valid ES modules for ClipboardHistory and SettingsStore", async () => {
  assert.ok(fs.existsSync(path.join(extCore, "ClipboardHistory.js")), "ClipboardHistory.js exists in extension core")
  assert.ok(fs.existsSync(path.join(extCore, "SettingsStore.js")), "SettingsStore.js exists in extension core")

  // Test dynamic ESM import
  const historyEsm = await import(`file://${path.join(extCore, "ClipboardHistory.js")}`)
  assert.equal(historyEsm.SCHEMA_VERSION, 2)
  assert.equal(typeof historyEsm.parseHistory, "function")
  assert.equal(typeof historyEsm.addEntry, "function")
  assert.equal(typeof historyEsm.applyLimit, "function")
  assert.equal(typeof historyEsm.serialize, "function")

  const entry = historyEsm.normalizeEntry("hello from ESM")
  assert.equal(entry.type, "text")
  assert.equal(entry.text, "hello from ESM")

  const settingsEsm = await import(`file://${path.join(extCore, "SettingsStore.js")}`)
  assert.equal(typeof settingsEsm.defaultSettings, "function")
  assert.equal(typeof settingsEsm.parseSettings, "function")
  assert.equal(typeof settingsEsm.resetCategory, "function")

  const def = settingsEsm.defaultSettings()
  assert.equal(def.general.defaultTab, "all")
  assert.equal(def.clipboard.historyLimit, 500)
  assert.equal(def.appearance.theme, "oled")

  for (const modName of ["EditorEngine.js", "VimEngine.js", "Keybindings.js", "ThemeDefinitions.js"]) {
    const mod = await import(`file://${path.join(extCore, modName)}`)
    assert.ok(Object.keys(mod).length > 0, `${modName} exports ESM symbols`)
  }
})

test("GNOME extension prefs.js uses Gtk.Adjustment and imports Gtk", () => {
  const prefsPath = path.join(__dirname, "../gnome-extension/clipora@amirlogs.github.io/prefs.js")
  const content = fs.readFileSync(prefsPath, "utf8")
  assert.match(content, /import\s+Gtk\s+from\s+['"]gi:\/\/Gtk['"]/, "prefs.js imports Gtk")
  assert.match(content, /new\s+Gtk\.Adjustment/, "prefs.js uses Gtk.Adjustment")
  assert.ok(!content.includes("Adw.Adjustment"), "prefs.js does not use non-existent Adw.Adjustment")
})

test("GNOME extension metadata supports GNOME 45-48 and PyQt6 QML host exists", () => {
  const extDir = path.join(__dirname, "../gnome-extension/clipora@amirlogs.github.io")
  const metadata = JSON.parse(fs.readFileSync(path.join(extDir, "metadata.json"), "utf8"))
  for (const ver of ["45", "46", "47", "48"]) {
    assert.ok(metadata["shell-version"].includes(ver), `metadata.json includes GNOME ${ver}`)
  }

  const qtHost = path.join(__dirname, "../gnome-qt/clipora_qt.py")
  assert.ok(fs.existsSync(qtHost), "gnome-qt/clipora_qt.py exists")
  assert.ok(fs.existsSync(path.join(__dirname, "../gnome-qt/qml/Quickshell/Quickshell.qml")), "Quickshell QML shim exists")
})
