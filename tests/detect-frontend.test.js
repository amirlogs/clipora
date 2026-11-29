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
