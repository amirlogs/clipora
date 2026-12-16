"use strict"

const test = require("node:test")
const assert = require("node:assert/strict")
const { execFileSync } = require("node:child_process")
const path = require("node:path")

const installScript = path.join(__dirname, "../scripts/install.sh")

function runDetect(frontendFlag, xdgDesktop) {
  const env = { ...process.env }
  if (xdgDesktop !== undefined) {
    env.XDG_CURRENT_DESKTOP = xdgDesktop
  } else {
    delete env.XDG_CURRENT_DESKTOP
  }

  const out = execFileSync("bash", [installScript, "--detect-frontend-only", frontendFlag || "auto", xdgDesktop || ""], { env }).toString().trim()
  return out
}

test("detect_frontend detects gnome vs quickshell appropriately", () => {
  // Desktop auto-detection
  assert.equal(runDetect("auto", "GNOME"), "gnome")
  assert.equal(runDetect("auto", "ubuntu:GNOME"), "gnome")
  assert.equal(runDetect("auto", "gnome-classic"), "gnome")
  assert.equal(runDetect("auto", "Mutter"), "gnome")

  assert.equal(runDetect("auto", "COSMIC"), "quickshell")
  assert.equal(runDetect("auto", "KDE"), "quickshell")
  assert.equal(runDetect("auto", "sway"), "quickshell")
  assert.equal(runDetect("auto", "Hyprland"), "quickshell")
  assert.equal(runDetect("auto", undefined), "quickshell")

  // Explicit forced flag overrides desktop
  assert.equal(runDetect("gnome", "COSMIC"), "gnome")
  assert.equal(runDetect("quickshell", "GNOME"), "quickshell")
})

test("install.sh --frontend=gnome completes and prints logout/login guidance", () => {
  const fs = require("node:fs")
  const os = require("node:os")
  const tmpHome = fs.mkdtempSync(path.join(os.tmpdir(), "clipora-test-"))
  try {
    const env = { ...process.env, HOME: tmpHome, XDG_CURRENT_DESKTOP: "ubuntu:GNOME" }
    const out = execFileSync("bash", [installScript, "--frontend=gnome", "--no-start"], { env }).toString()
    assert.match(out, /Clipora GNOME installation complete!/)
    assert.match(out, /GNOME Shell only discovers new\/updated extensions on session startup\./)
    assert.match(out, /gnome-extensions enable clipora@amirlogs\.github\.io/)
    assert.match(out, /gnome-extensions info clipora@amirlogs\.github\.io/)
    assert.ok(fs.existsSync(path.join(tmpHome, ".local/share/gnome-shell/extensions/clipora@amirlogs.github.io/metadata.json")))
    assert.ok(fs.existsSync(path.join(tmpHome, ".local/share/applications/clipora.desktop")))
    assert.ok(fs.existsSync(path.join(tmpHome, ".config/autostart/clipora.desktop")))
  } finally {
    fs.rmSync(tmpHome, { recursive: true, force: true })
  }
})
