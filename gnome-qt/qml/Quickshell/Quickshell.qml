pragma Singleton
import QtQuick

QtObject {
  id: root

  readonly property var screens: typeof _cliporaHost !== "undefined" ? _cliporaHost.screens() : []

  function env(name) {
    if (typeof _cliporaHost !== "undefined") return _cliporaHost.env(String(name || ""))
    return ""
  }

  function execDetached(cmd) {
    if (typeof _cliporaHost !== "undefined") _cliporaHost.execDetached(cmd)
  }

  function iconPath(name, fallback) {
    return fallback || ""
  }
}
