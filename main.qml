import QtQuick
import Quickshell
import Quickshell.Io

Scope {
  id: app

  Clipboard {
    id: clipboard
  }

  IpcHandler {
    target: "clipora"

    function toggle(): string {
      if (clipboard.settingsWindowItem.opened && clipboard.settingsWindowItem.recordingScope !== "") {
        clipboard.settingsWindowItem.notifyExternalShortcut("global", "openClipboard")
        return "recording-conflict"
      }
      clipboard.toggle()
      return clipboard.opened ? "opened" : "closed"
    }

    function open(): string {
      if (clipboard.settingsWindowItem.opened && clipboard.settingsWindowItem.recordingScope !== "") {
        clipboard.settingsWindowItem.notifyExternalShortcut("global", "openClipboard")
        return "recording-conflict"
      }
      clipboard.open("{}")
      return "opened"
    }

    function close(): string {
      clipboard.close()
      return "closed"
    }

    function status(): string {
      return clipboard.opened ? "opened" : "closed"
    }

    function togglePin(): string {
      clipboard.togglePinIndex(clipboard.selectedIndex)
      return "ok"
    }

    function togglePanel(): string {
      clipboard.togglePanelFocus()
      return clipboard.activePanel
    }

    function activePanel(): string {
      return clipboard.activePanel
    }

    function startOcr(): string {
      if (clipboard.settingsWindowItem.opened && clipboard.settingsWindowItem.recordingScope !== "") {
        clipboard.settingsWindowItem.notifyExternalShortcut("global", "ocrExtract")
        return "recording-conflict"
      }
      clipboard.startOcr(false)
      return "ocr"
    }

    function openAndOcr(): string {
      if (clipboard.settingsWindowItem.opened && clipboard.settingsWindowItem.recordingScope !== "") {
        clipboard.settingsWindowItem.notifyExternalShortcut("global", "clipboardAndOcr")
        return "recording-conflict"
      }
      clipboard.startOcr()
      return "open-ocr"
    }

    function openSettings(): string {
      clipboard.openAdvancedSettings()
      return "settings"
    }

    function openQuickSettings(): string {
      clipboard.open("{}")
      clipboard.quickSettingsOpen = true
      return "quickSettings"
    }

    function openSettingsCategory(cat: string): string {
      clipboard.openAdvancedSettings()
      clipboard.settingsWindowItem.activeCategory = cat
      return cat
    }
  }
}
