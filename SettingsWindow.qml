import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "SettingsStore.js" as SettingsStore
import "Keybindings.js" as Keybindings
import "ClipboardHistory.js" as ClipboardHistory
import "ThemeDefinitions.js" as ThemeDefinitions

FloatingWindow {
  id: win

  property bool opened: false
  property var settings: SettingsStore.defaultSettings()
  property var keybindings: Keybindings.defaultConfig()
  property var installedOcrLangs: []
  property var externalShortcuts: []
  property string shortcutSyncError: ""
  property var clipboardEntries: []
  property int historyCount: 0
  property int pinnedCount: 0
  property int orphanImagesCount: 0
  property string clipboardStatusMessage: ""
  property bool systemIsDark: true
  property string systemAccentHex: ""
  readonly property var previewColors: ThemeDefinitions.resolveColors(
    win.settings.appearance,
    win.systemIsDark,
    win.systemAccentHex
  )
  property string activeCategory: "general"
  property string previewBackdrop: "wallpaper"
  property string searchQuery: ""
  property string recordingScope: ""
  property string recordingAction: ""
  property var keyConflicts: []
  property var pendingOverride: null
  property var pendingCleanupConfirm: null

  signal updateSettings(var nextSettings)
  signal updateKeybindings(var nextKeybindings, var overrideCombos)
  signal resetDefaults()
  signal manualCleanup(int hours)
  signal clearUnpinnedHistory()
  signal cleanupOrphanImages()
  signal windowClosed()

  visible: opened
  title: "Clipora Settings"
  implicitWidth: Math.min(900, Screen.width - 40)
  implicitHeight: Math.min(640, Screen.height - 40)
  color: Commons.Color.menu.background

  onVisibleChanged: {
    if (visible) {
      Qt.callLater(function() { settingsKeys.forceActiveFocus() })
    } else if (opened) {
      opened = false
      recordingScope = ""
      recordingAction = ""
      pendingOverride = null
      pendingCleanupConfirm = null
      windowClosed()
    }
  }

  function countOlderThan(hours) {
    if (!win.clipboardEntries || !Array.isArray(win.clipboardEntries)) return 0
    return ClipboardHistory.countOlderThanHours(win.clipboardEntries, hours)
  }

  function requestCleanupConfirm(actionType, hours, count) {
    if (count <= 0) return

    var title = ""
    var desc = ""
    var confirmBtn = ""

    if (actionType === "olderThan") {
      var timeLabel = hours === 24 ? "24 hours" : (hours === 168 ? "7 days" : (hours === 720 ? "30 days" : (hours + " hours")))
      var timeBadge = hours === 24 ? "24h" : (hours === 168 ? "7d" : (hours === 720 ? "30d" : (hours + "h")))
      title = "Remove Entries Older Than " + timeBadge + "?"
      desc = "This will permanently delete " + count + " unpinned " + (count === 1 ? "entry" : "entries") + " older than " + timeLabel + ".\n\nPinned entries are kept safe."
      confirmBtn = "Delete " + count + " " + (count === 1 ? "Entry" : "Entries")
    } else if (actionType === "clearUnpinned") {
      title = "Clear All Unpinned History?"
      desc = "This will permanently delete all " + count + " unpinned " + (count === 1 ? "entry" : "entries") + " in clipboard history.\n\nYour " + win.pinnedCount + " pinned " + (win.pinnedCount === 1 ? "entry is" : "entries are") + " kept safe."
      confirmBtn = "Clear " + count + " " + (count === 1 ? "Entry" : "Entries")
    } else if (actionType === "orphanImages") {
      title = "Clean Orphan Image Cache?"
      desc = "This will permanently delete " + count + " cached orphan image " + (count === 1 ? "file" : "files") + " not referenced by your clipboard history."
      confirmBtn = "Clean " + count + " " + (count === 1 ? "Image" : "Images")
    }

    win.pendingCleanupConfirm = {
      actionType: actionType,
      hours: hours || 0,
      count: count,
      title: title,
      description: desc,
      confirmText: confirmBtn
    }
  }

  function executePendingCleanup() {
    if (!win.pendingCleanupConfirm) return
    var p = win.pendingCleanupConfirm
    win.pendingCleanupConfirm = null

    if (p.actionType === "olderThan") {
      win.manualCleanup(p.hours)
    } else if (p.actionType === "clearUnpinned") {
      win.clearUnpinnedHistory()
    } else if (p.actionType === "orphanImages") {
      win.cleanupOrphanImages()
    }
  }

  function mutateSetting(mutator) {
    var next = SettingsStore.parseSettings(win.settings)
    mutator(next)
    win.settings = next
    win.updateSettings(next)
  }

  function actionLabelFor(scope, action) {
    var labels = {
      "global:openClipboard": "Open clipboard (Global)",
      "global:ocrExtract": "Screen OCR (Global)",
      "global:clipboardAndOcr": "Clipboard + OCR (Global)",
      "app:switchPanel": "Switch panel (Application)",
      "app:switchTab": "Next tab (Application)",
      "app:tabPinned": "Pinned tab (Application)",
      "app:togglePin": "Pin / Unpin (Application)",
      "app:deleteEntry": "Delete entry (Application)",
      "app:clearHistory": "Clear history (Application)",
      "app:undoDelete": "Undo delete (Application)",
      "app:startOcr": "Start OCR (Application)",
      "app:openSettings": "Open settings (Application)",
      "normal:undo": "Undo (Normal editor)",
      "normal:redo": "Redo (Normal editor)",
      "normal:copySelection": "Copy selection (Normal editor)",
      "normal:cutSelection": "Cut selection (Normal editor)",
      "normal:paste": "Paste (Normal editor)",
      "normal:selectAll": "Select all (Normal editor)",
      "normal:find": "Find in text (Normal editor)",
      "vim:undo": "Undo (Vim editor)",
      "vim:redo": "Redo (Vim editor)"
    }
    return labels[scope + ":" + action] || (scope + "." + action)
  }

  function findBindingConflicts(scope, action, combo) {
    var norm = (scope === "vim" && String(combo).indexOf("+") < 0)
      ? String(combo || "")
      : Keybindings.normalizeCombo(combo)
    if (!norm) return []

    var conflicts = []
    var checkScopes = [scope]
    if (scope === "global") checkScopes.push("app")
    else if (scope === "app") checkScopes.push("global")

    for (var s = 0; s < checkScopes.length; s++) {
      var sc = checkScopes[s]
      var map = win.keybindings[sc] || {}
      for (var act in map) {
        if (sc === scope && act === action) continue
        var existing = (sc === "vim" && String(map[act]).indexOf("+") < 0)
          ? String(map[act] || "")
          : Keybindings.normalizeCombo(map[act])
        if (existing && existing === norm) {
          conflicts.push({
            type: "internal",
            scope: sc,
            action: act,
            combo: norm,
            label: win.actionLabelFor(sc, act)
          })
        }
      }
    }

    if (scope === "global" && Array.isArray(win.externalShortcuts)) {
      for (var e = 0; e < win.externalShortcuts.length; e++) {
        var ext = win.externalShortcuts[e]
        if (!ext || !ext.combo) continue
        if (Keybindings.normalizeCombo(ext.combo) === norm) {
          conflicts.push({
            type: "external",
            combo: norm,
            label: ext.label + " (COSMIC System Shortcut)"
          })
        }
      }
    }

    return conflicts
  }

  function notifyExternalShortcut(triggeredScope, triggeredAction) {
    if (!win.recordingScope || !win.recordingAction) return
    var combo = win.comboFor(triggeredScope, triggeredAction)
    if (!combo) return
    if (win.recordingScope === triggeredScope && win.recordingAction === triggeredAction) {
      win.recordingScope = ""
      win.recordingAction = ""
      return
    }
    win.recordBinding(win.recordingScope, win.recordingAction, combo)
  }

  function recordBinding(scope, action, combo) {
    win.recordingScope = ""
    win.recordingAction = ""
    if (combo) {
      var conflicts = win.findBindingConflicts(scope, action, combo)
      if (conflicts.length > 0) {
        win.pendingOverride = {
          scope: scope,
          action: action,
          combo: combo,
          conflicts: conflicts
        }
        return
      }
    }
    var res = Keybindings.setBinding(win.keybindings, scope, action, combo)
    win.keyConflicts = res.conflicts
    win.updateKeybindings(res.config, [])
  }

  function confirmOverride() {
    if (!win.pendingOverride) return
    var p = win.pendingOverride
    win.pendingOverride = null

    var next = Keybindings.cloneConfig(win.keybindings)
    var extOverrides = []
    for (var i = 0; i < p.conflicts.length; i++) {
      var c = p.conflicts[i]
      if (c.type === "internal" && next[c.scope] && next[c.scope][c.action] !== undefined) {
        next[c.scope][c.action] = ""
      } else if (c.type === "external" && c.combo) {
        extOverrides.push(c.combo)
      }
    }
    var res = Keybindings.setBinding(next, p.scope, p.action, p.combo)
    win.keyConflicts = res.conflicts
    win.updateKeybindings(res.config, extOverrides)
  }

  function hasLang(code) {
    return win.installedOcrLangs.indexOf(code) >= 0
  }

  function comboFor(scope, action) {
    return (win.keybindings[scope] && win.keybindings[scope][action]) || ""
  }

  function isConflicted(scope, action) {
    for (var i = 0; i < win.keyConflicts.length; i++) {
      var c = win.keyConflicts[i]
      if ((c.scopeA === scope && c.actionA === action) || (c.scopeB === scope && c.actionB === action)) return true
    }
    return false
  }

  readonly property var categories: [
    { key: "general",    label: "General" },
    { key: "keys",       label: "Keyboard & Shortcuts" },
    { key: "editor",     label: "Editor" },
    { key: "navigation", label: "Navigation" },
    { key: "clipboard",  label: "Clipboard" },
    { key: "ocr",        label: "OCR" },
    { key: "appearance", label: "Appearance" },
    { key: "layout",     label: "Window & Layout" }
  ]

  Rectangle {
    id: frame
    anchors.fill: parent
    color: Commons.Color.menu.background

    Item {
      id: settingsKeys
      anchors.fill: parent
      focus: win.visible

      Keys.onPressed: function(event) {
        if (win.pendingCleanupConfirm) {
          if (event.key === Qt.Key_Escape) {
            win.pendingCleanupConfirm = null
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            win.executePendingCleanup()
            event.accepted = true
          }
          return
        }

        if (win.pendingOverride) {
          if (event.key === Qt.Key_Escape) {
            win.pendingOverride = null
            event.accepted = true
          } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            win.confirmOverride()
            event.accepted = true
          }
          return
        }

        if (win.recordingScope && win.recordingAction) {
          if (event.key === Qt.Key_Escape) {
            win.recordingScope = ""
            win.recordingAction = ""
            event.accepted = true
            return
          }
          if ((event.key === Qt.Key_Backspace || event.key === Qt.Key_Delete) && !event.modifiers) {
            win.recordBinding(win.recordingScope, win.recordingAction, "")
            event.accepted = true
            return
          }
          var qtCodes = {
            Key_Tab: Qt.Key_Tab, Key_Backtab: Qt.Key_Backtab, Key_Delete: Qt.Key_Delete,
            Key_Backspace: Qt.Key_Backspace, Key_Escape: Qt.Key_Escape, Key_Return: Qt.Key_Return,
            Key_Enter: Qt.Key_Enter, Key_Space: Qt.Key_Space,
            Key_Left: Qt.Key_Left, Key_Right: Qt.Key_Right, Key_Up: Qt.Key_Up, Key_Down: Qt.Key_Down,
            Key_Home: Qt.Key_Home, Key_End: Qt.Key_End, Key_PageUp: Qt.Key_PageUp, Key_PageDown: Qt.Key_PageDown,
            Key_F1: Qt.Key_F1, Key_F3: Qt.Key_F3, Key_F12: Qt.Key_F12,
            Key_Comma: Qt.Key_Comma, Key_Period: Qt.Key_Period, Key_Slash: Qt.Key_Slash,
            Key_Control: Qt.Key_Control, Key_Shift: Qt.Key_Shift, Key_Alt: Qt.Key_Alt, Key_Meta: Qt.Key_Meta
          }
          var combo = Keybindings.qtEventToCombo(event.key, event.modifiers, event.text, qtCodes)
          if (combo) {
            win.recordBinding(win.recordingScope, win.recordingAction, combo)
          }
          event.accepted = true
          return
        }

        if (event.key === Qt.Key_Escape) {
          if (win.searchQuery) win.searchQuery = ""
          else win.opened = false
          event.accepted = true
        } else if (event.key === Qt.Key_Backspace) {
          win.searchQuery = win.searchQuery.slice(0, -1)
          event.accepted = true
        } else if (!event.modifiers && event.text && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
          win.searchQuery += event.text
          event.accepted = true
        }
      }
    }

    Row {
      anchors.fill: parent
      anchors.margins: Style.space(16)
      spacing: 0

      // ── SIDEBAR ──────────────────────────────────────────────────────────
      Item {
        width: Style.space(196)
        height: parent.height

        Column {
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.bottom: resetLinkItem.top
          spacing: 0

          // Window title
          Item {
            width: parent.width
            height: Style.space(44)

            Text {
              anchors.left: parent.left
              anchors.leftMargin: Style.space(14)
              anchors.verticalCenter: parent.verticalCenter
              text: "Settings"
              color: Commons.Color.menu.text
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.heading
              font.weight: Font.DemiBold
            }
          }

          // Search box
          Rectangle {
            width: parent.width
            height: Style.space(34)
            radius: Math.max(4, Style.space(5))
            color: Util.alpha(Commons.Color.menu.text, 0.07)
            border.width: 1
            border.color: win.searchQuery.length > 0
              ? Util.alpha(Commons.Color.accent, 0.5)
              : Util.alpha(Commons.Color.menu.text, 0.14)

            Row {
              anchors.fill: parent
              anchors.leftMargin: Style.space(10)
              anchors.rightMargin: Style.space(8)

              Text {
                width: parent.width - (clearSearchBtn.visible ? clearSearchBtn.width + Style.space(4) : 0)
                height: parent.height
                verticalAlignment: Text.AlignVCenter
                textFormat: Text.PlainText
                text: win.searchQuery || "Search settings…"
                color: Commons.Color.menu.text
                opacity: win.searchQuery ? 1.0 : 0.45
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                elide: Text.ElideRight
              }

              Text {
                id: clearSearchBtn
                visible: win.searchQuery.length > 0
                anchors.verticalCenter: parent.verticalCenter
                text: "✕"
                color: Util.alpha(Commons.Color.menu.text, 0.6)
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.caption
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    win.searchQuery = ""
                    settingsKeys.forceActiveFocus()
                  }
                }
              }
            }

            MouseArea {
              anchors.fill: parent
              z: -1
              cursorShape: Qt.IBeamCursor
              onClicked: settingsKeys.forceActiveFocus()
            }
          }

          Item { width: 1; height: Style.space(8) }

          // Category items
          Repeater {
            model: win.categories

            Item {
              required property var modelData
              readonly property bool active: !win.searchQuery && win.activeCategory === modelData.key

              width: parent.width
              height: Style.space(38)

              // Active left bar
              Rectangle {
                visible: active
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: Style.space(4)
                anchors.bottomMargin: Style.space(4)
                width: Style.space(2)
                radius: Style.space(1)
                color: Commons.Color.menu.selectedText
              }

              // Active background
              Rectangle {
                visible: active
                anchors.fill: parent
                anchors.leftMargin: Style.space(2)
                radius: Math.max(4, Style.space(5))
                color: Util.alpha(Commons.Color.menu.selectedText, 0.08)
              }

              // Hover background
              Rectangle {
                visible: !active && sidebarItemMouse.containsMouse
                anchors.fill: parent
                anchors.leftMargin: Style.space(2)
                radius: Math.max(4, Style.space(5))
                color: Util.alpha(Commons.Color.menu.text, 0.05)
              }

              Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.space(14)
                textFormat: Text.PlainText
                text: modelData.label
                color: active ? Commons.Color.menu.selectedText : Commons.Color.menu.text
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.body
                font.weight: active ? Font.DemiBold : Font.Normal
                opacity: active ? 1.0 : 0.72
              }

              MouseArea {
                id: sidebarItemMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  win.searchQuery = ""
                  win.activeCategory = modelData.key
                }
              }
            }
          }
        }

        // Reset to Defaults — anchored to bottom
        Item {
          id: resetLinkItem
          width: parent.width
          height: Style.space(32)
          anchors.bottom: parent.bottom

          Text {
            anchors.left: parent.left
            anchors.leftMargin: Style.space(14)
            anchors.verticalCenter: parent.verticalCenter
            text: "Reset to Defaults"
            color: resetMouse.containsMouse ? Commons.Color.urgent : Util.alpha(Commons.Color.urgent, 0.7)
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.bodySmall
          }

          MouseArea {
            id: resetMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: win.resetDefaults()
          }
        }
      }

      // Sidebar divider
      Rectangle {
        width: 1
        height: parent.height
        color: Util.alpha(Commons.Color.menu.border, 0.2)
      }

      Item { width: Style.space(16); height: 1 }

      // ── CONTENT PANE ─────────────────────────────────────────────────────
      Flickable {
        id: contentFlick
        width: parent.width - Style.space(196) - 1 - Style.space(16)
        height: parent.height
        clip: true
        contentWidth: width
        contentHeight: contentCol.implicitHeight + Style.space(24)
        boundsBehavior: Flickable.StopAtBounds

        Column {
          id: contentCol
          width: parent.width
          spacing: Style.space(24)

          // ── GENERAL ────────────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Default Tab Close on Copy Startup Behavior", "General", win.searchQuery)
              : win.activeCategory === "general"
            width: parent.width
            spacing: 0

            // Page title
            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "General"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            SettingsSection { title: "Startup"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Default tab"
              description: "Which tab opens when the clipboard is shown."
              SSegment {
                model: [
                  { val: "all",     label: "All" },
                  { val: "pinned",  label: "Pinned" }
                ]
                currentValue: win.settings.general.defaultTab
                onSelected: function(v) { win.mutateSetting(function(s) { s.general.defaultTab = v }) }
              }
            }

            SettingsSection { title: "Behavior"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Close after copy"
              description: "Dismiss the clipboard overlay after choosing or copying an entry."
              SSwitch {
                checked: win.settings.general.closeOnCopy
                onToggled: win.mutateSetting(function(s) { s.general.closeOnCopy = !s.general.closeOnCopy })
              }
            }
          }

          // ── KEYBOARD & SHORTCUTS ────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Keyboard Shortcuts Keybindings Vim Global App Editor", "Shortcuts", win.searchQuery)
              : win.activeCategory === "keys"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Keyboard & Shortcuts"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            WarningBanner {
              visible: win.shortcutSyncError.length > 0
              width: parent.width
              message: "COSMIC shortcut sync error: " + win.shortcutSyncError
            }

            WarningBanner {
              visible: win.keyConflicts.length > 0
              width: parent.width
              message: win.keyConflicts.length > 0
                ? ("Shortcut conflict: " + win.keyConflicts[0].combo + " is used by both " + win.keyConflicts[0].actionA + " and " + win.keyConflicts[0].actionB + ".")
                : ""
            }

            SettingsSection { title: "Global"; width: parent.width }

            Rectangle {
              width: parent.width
              height: globalGroupCol.implicitHeight
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              Column {
                id: globalGroupCol
                width: parent.width

                Repeater {
                  model: [
                    { scope: "global", action: "openClipboard",   label: "Open clipboard",     description: "Show or hide the clipboard overlay." },
                    { scope: "global", action: "ocrExtract",      label: "Screen OCR",          description: "Select a screen region and extract text." },
                    { scope: "global", action: "clipboardAndOcr", label: "Clipboard + OCR",     description: "Open the clipboard and trigger OCR." }
                  ]
                  KeycapRow {
                    required property var modelData
                    required property int index
                    width: parent.width
                    label: modelData.label
                    description: modelData.description
                    showDivider: index < 2
                    comboString: win.comboFor(modelData.scope, modelData.action)
                    recording: win.recordingScope === modelData.scope && win.recordingAction === modelData.action
                    conflicted: win.isConflicted(modelData.scope, modelData.action)
                    onEdit: {
                      win.recordingScope = modelData.scope
                      win.recordingAction = modelData.action
                      settingsKeys.forceActiveFocus()
                    }
                    onCancel: {
                      win.recordingScope = ""
                      win.recordingAction = ""
                    }
                    onClear: win.recordBinding(modelData.scope, modelData.action, "")
                  }
                }
              }
            }

            SettingsSection { title: "Application"; width: parent.width }

            Rectangle {
              width: parent.width
              height: appGroupCol.implicitHeight
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              Column {
                id: appGroupCol
                width: parent.width

                Repeater {
                  model: [
                    { scope: "app", action: "switchPanel",   label: "Switch panel",        description: "Move focus between the list and editor." },
                    { scope: "app", action: "switchTab",     label: "Switch tab",           description: "Toggle between All and Pinned tabs." },
                    { scope: "app", action: "togglePin",     label: "Pin / Unpin",          description: "Toggle the pin state of the selected entry." },
                    { scope: "app", action: "deleteEntry",   label: "Delete entry",         description: "Remove the selected entry from history." },
                    { scope: "app", action: "undoDelete",    label: "Undo delete",          description: "Restore the last deleted entry." },
                    { scope: "app", action: "startOcr",      label: "Start OCR",            description: "Begin a screen-region capture." },
                    { scope: "app", action: "openSettings",  label: "Open settings",        description: "Open the advanced settings window." }
                  ]
                  KeycapRow {
                    required property var modelData
                    required property int index
                    width: parent.width
                    label: modelData.label
                    description: modelData.description
                    showDivider: index < 6
                    comboString: win.comboFor(modelData.scope, modelData.action)
                    recording: win.recordingScope === modelData.scope && win.recordingAction === modelData.action
                    conflicted: win.isConflicted(modelData.scope, modelData.action)
                    onEdit: {
                      win.recordingScope = modelData.scope
                      win.recordingAction = modelData.action
                      settingsKeys.forceActiveFocus()
                    }
                    onCancel: {
                      win.recordingScope = ""
                      win.recordingAction = ""
                    }
                    onClear: win.recordBinding(modelData.scope, modelData.action, "")
                  }
                }
              }
            }

            SettingsSection { title: "Normal editor"; width: parent.width }

            Rectangle {
              width: parent.width
              height: normalGroupCol.implicitHeight
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              Column {
                id: normalGroupCol
                width: parent.width

                Repeater {
                  model: [
                    { scope: "normal", action: "undo",           label: "Undo" },
                    { scope: "normal", action: "redo",           label: "Redo" },
                    { scope: "normal", action: "copySelection",  label: "Copy selection" },
                    { scope: "normal", action: "paste",          label: "Paste" },
                    { scope: "normal", action: "find",           label: "Find in text" }
                  ]
                  KeycapRow {
                    required property var modelData
                    required property int index
                    width: parent.width
                    label: modelData.label
                    showDivider: index < 4
                    comboString: win.comboFor(modelData.scope, modelData.action)
                    recording: win.recordingScope === modelData.scope && win.recordingAction === modelData.action
                    conflicted: win.isConflicted(modelData.scope, modelData.action)
                    onEdit: {
                      win.recordingScope = modelData.scope
                      win.recordingAction = modelData.action
                      settingsKeys.forceActiveFocus()
                    }
                    onCancel: {
                      win.recordingScope = ""
                      win.recordingAction = ""
                    }
                    onClear: win.recordBinding(modelData.scope, modelData.action, "")
                  }
                }
              }
            }

            SettingsSection { title: "Vim editor"; width: parent.width }

            Rectangle {
              width: parent.width
              height: vimGroupCol.implicitHeight
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              Column {
                id: vimGroupCol
                width: parent.width

                Repeater {
                  model: [
                    { scope: "vim", action: "undo", label: "Undo" },
                    { scope: "vim", action: "redo", label: "Redo" }
                  ]
                  KeycapRow {
                    required property var modelData
                    required property int index
                    width: parent.width
                    label: modelData.label
                    showDivider: index < 1
                    comboString: win.comboFor(modelData.scope, modelData.action)
                    recording: win.recordingScope === modelData.scope && win.recordingAction === modelData.action
                    conflicted: win.isConflicted(modelData.scope, modelData.action)
                    onEdit: {
                      win.recordingScope = modelData.scope
                      win.recordingAction = modelData.action
                      settingsKeys.forceActiveFocus()
                    }
                    onCancel: {
                      win.recordingScope = ""
                      win.recordingAction = ""
                    }
                    onClear: win.recordBinding(modelData.scope, modelData.action, "")
                  }
                }
              }
            }
          }

          // ── EDITOR ──────────────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Editor Vim Mode jk Exit Cursor Style Font Size", "Vim", win.searchQuery)
              : win.activeCategory === "editor"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Editor"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            SettingsSection { title: "Editing mode"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Vim mode"
              description: "Modal editing with Normal, Insert, and Visual modes."
              SSwitch {
                checked: win.settings.editor.vimMode
                onToggled: win.mutateSetting(function(s) { s.editor.vimMode = !s.editor.vimMode })
              }
            }

            SettingsRow {
              width: parent.width
              label: "jk exit Insert"
              description: "Press j then k quickly to exit Insert mode."
              disabled: !win.settings.editor.vimMode
              SSwitch {
                checked: win.settings.editor.jkExit
                onToggled: win.mutateSetting(function(s) { s.editor.jkExit = !s.editor.jkExit })
              }
            }

            SettingsSection { title: "Cursor"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Normal mode cursor"
              description: "Cursor shape in Normal navigation mode."
              SSegment {
                model: [
                  { val: "block",     label: "Block" },
                  { val: "line",      label: "Line" },
                  { val: "underline", label: "Underline" }
                ]
                currentValue: win.settings.editor.normalCursorStyle || "block"
                onSelected: function(v) { win.mutateSetting(function(s) { s.editor.normalCursorStyle = v }) }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Insert mode cursor"
              description: "Cursor shape in Insert typing mode."
              SSegment {
                model: [
                  { val: "line",      label: "Line" },
                  { val: "block",     label: "Block" },
                  { val: "underline", label: "Underline" }
                ]
                currentValue: win.settings.editor.insertCursorStyle || "line"
                onSelected: function(v) { win.mutateSetting(function(s) { s.editor.insertCursorStyle = v }) }
              }
            }

            SettingsSection { title: "Typography"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Editor font size"
              SSegment {
                model: [
                  { val: 12, label: "12px" },
                  { val: 14, label: "14px" },
                  { val: 16, label: "16px" },
                  { val: 18, label: "18px" }
                ]
                currentValue: win.settings.editor.fontSize
                onSelected: function(v) { win.mutateSetting(function(s) { s.editor.fontSize = v }) }
              }
            }
          }

          // ── NAVIGATION ──────────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Navigation Wrap Selection", "Panels", win.searchQuery)
              : win.activeCategory === "navigation"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Navigation"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            SettingsSection { title: "List behavior"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Wrap selection"
              description: "Moving past the last entry wraps back to the first, and vice versa."
              SSwitch {
                checked: win.settings.navigation.wrapSelection
                onToggled: win.mutateSetting(function(s) { s.navigation.wrapSelection = !s.navigation.wrapSelection })
              }
            }
          }

          // ── CLIPBOARD & RETENTION ───────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Clipboard History Limit Retention Cleanup Age", "Retention", win.searchQuery)
              : win.activeCategory === "clipboard"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                text: "Clipboard & Retention"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
              Text {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                text: win.historyCount + " unpinned · " + win.pinnedCount + " pinned"
                color: Util.alpha(Commons.Color.menu.text, 0.55)
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
              }
            }

            SettingsSection { title: "History capacity"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Maximum entries"
              description: "Pinned entries are not counted towards this limit."
              SDropdown {
                width: Style.space(150)
                model: [
                  { val: 100,  label: "100 entries" },
                  { val: 250,  label: "250 entries" },
                  { val: 500,  label: "500 entries" },
                  { val: 1000, label: "1000 entries" },
                  { val: -1,   label: "Unlimited" }
                ]
                currentValue: win.settings.clipboard.historyLimit
                onSelected: function(v) { win.mutateSetting(function(s) { s.clipboard.historyLimit = v }) }
              }
            }

            SettingsSection { title: "Automatic cleanup"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Remove entries older than"
              description: "Pinned entries are always protected from automatic cleanup."
              SDropdown {
                width: Style.space(150)
                model: [
                  { val: 0,    label: "Never" },
                  { val: 24,   label: "24 hours" },
                  { val: 168,  label: "7 days" },
                  { val: 720,  label: "30 days" },
                  { val: 2160, label: "90 days" }
                ]
                currentValue: win.settings.clipboard.autoCleanupHours
                onSelected: function(v) { win.mutateSetting(function(s) { s.clipboard.autoCleanupHours = v }) }
              }
            }

            SettingsSection { title: "Manual cleanup"; width: parent.width }

            WarningBanner {
              width: parent.width
              message: "These actions permanently remove clipboard data. Pinned entries are always preserved."
            }

            Item { width: 1; height: Style.space(8) }

            // Grouped card container (COSMIC Settings style)
            Rectangle {
              width: parent.width
              height: cleanupListCol.implicitHeight + Style.space(16)
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              Column {
                id: cleanupListCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Style.space(8)
                spacing: Style.space(6)

                Repeater {
                  model: [
                    { type: "olderThan", hrs: 24,  title: "Remove older than 24 hours", desc: "Unpinned entries older than 1 day", count: win.countOlderThan(24) },
                    { type: "olderThan", hrs: 168, title: "Remove older than 7 days",   desc: "Unpinned entries older than 1 week", count: win.countOlderThan(168) },
                    { type: "olderThan", hrs: 720, title: "Remove older than 30 days",  desc: "Unpinned entries older than 1 month", count: win.countOlderThan(720) },
                    { type: "clearUnpinned", hrs: 0, title: "Clear unpinned history", desc: "Deletes all unpinned history (" + win.pinnedCount + " pinned kept safe)", count: win.historyCount },
                    { type: "orphanImages", hrs: 0, title: "Clean orphan image cache", desc: "Unreferenced screenshot and image cache files", count: win.orphanImagesCount }
                  ]

                  Rectangle {
                    required property var modelData
                    width: parent.width
                    height: Style.space(48)
                    radius: Math.max(4, Style.space(6))
                    color: Util.alpha(Commons.Color.menu.text, 0.02)
                    border.width: 1
                    border.color: Util.alpha(Commons.Color.menu.text, 0.06)

                    Row {
                      anchors.left: parent.left
                      anchors.leftMargin: Style.space(12)
                      anchors.right: actionSlot.left
                      anchors.rightMargin: Style.space(12)
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)

                      Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: Style.space(2)

                        Text {
                          text: modelData.title
                          color: Commons.Color.menu.text
                          font.family: Style.font.menuFamily
                          font.pixelSize: Style.font.body
                          font.weight: Font.DemiBold
                        }

                        Text {
                          text: modelData.desc
                          color: Util.alpha(Commons.Color.menu.text, 0.5)
                          font.family: Style.font.menuFamily
                          font.pixelSize: Style.font.caption
                        }
                      }
                    }

                    Row {
                      id: actionSlot
                      anchors.right: parent.right
                      anchors.rightMargin: Style.space(10)
                      anchors.verticalCenter: parent.verticalCenter
                      spacing: Style.space(8)

                      // Live count pill badge
                      Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: Style.space(22)
                        width: countBadgeText.implicitWidth + Style.space(12)
                        radius: height / 2
                        color: modelData.count > 0 ? Util.alpha(Commons.Color.urgent, 0.15) : Util.alpha(Commons.Color.menu.text, 0.06)
                        border.width: 1
                        border.color: modelData.count > 0 ? Util.alpha(Commons.Color.urgent, 0.35) : Util.alpha(Commons.Color.menu.text, 0.12)

                        Text {
                          id: countBadgeText
                          anchors.centerIn: parent
                          text: modelData.count > 0 ? (modelData.count + (modelData.type === "orphanImages" ? (modelData.count === 1 ? " image" : " images") : (modelData.count === 1 ? " item" : " items"))) : "0 items"
                          color: modelData.count > 0 ? Commons.Color.urgent : Util.alpha(Commons.Color.menu.text, 0.45)
                          font.family: Style.font.menuFamily
                          font.pixelSize: Style.font.caption
                          font.weight: Font.DemiBold
                        }
                      }

                      // Trigger Button
                      Rectangle {
                        id: actionBtn
                        readonly property bool isEnabled: modelData.count > 0
                        anchors.verticalCenter: parent.verticalCenter
                        height: Style.space(30)
                        width: actionBtnText.implicitWidth + Style.space(20)
                        radius: Math.max(4, Style.space(5))
                        color: actionBtn.isEnabled
                          ? (actMouse.containsMouse ? Util.alpha(Commons.Color.urgent, 0.24) : Util.alpha(Commons.Color.urgent, 0.12))
                          : Util.alpha(Commons.Color.menu.text, 0.04)
                        border.width: 1
                        border.color: actionBtn.isEnabled
                          ? Util.alpha(Commons.Color.urgent, actMouse.containsMouse ? 0.65 : 0.35)
                          : Util.alpha(Commons.Color.menu.text, 0.1)
                        opacity: actionBtn.isEnabled ? 1.0 : 0.42

                        Text {
                          id: actionBtnText
                          anchors.centerIn: parent
                          text: actionBtn.isEnabled ? (modelData.type === "orphanImages" ? "Clean..." : (modelData.type === "clearUnpinned" ? "Clear..." : "Remove...")) : "No entries"
                          color: actionBtn.isEnabled ? Commons.Color.urgent : Commons.Color.menu.text
                          font.family: Style.font.menuFamily
                          font.pixelSize: Style.font.bodySmall
                          font.weight: Font.DemiBold
                        }

                        MouseArea {
                          id: actMouse
                          anchors.fill: parent
                          hoverEnabled: actionBtn.isEnabled
                          cursorShape: actionBtn.isEnabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                          onClicked: {
                            if (actionBtn.isEnabled) {
                              win.requestCleanupConfirm(modelData.type, modelData.hrs, modelData.count)
                            }
                          }
                        }
                      }
                    }
                  }
                }
              }
            }

            Item {
              visible: win.clipboardStatusMessage.length > 0
              width: parent.width
              height: Style.space(32)

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: win.clipboardStatusMessage
                color: Commons.Color.accent
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                font.weight: Font.Medium
              }
            }
          }

          // ── OCR ─────────────────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("OCR Language English Tesseract Screen Extraction", "OCR", win.searchQuery)
              : win.activeCategory === "ocr"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "OCR"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            SettingsSection { title: "Feature"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Screen text extraction"
              description: "Select a screen region and extract text using Tesseract OCR."
              SSwitch {
                checked: win.settings.ocr.enabled
                onToggled: win.mutateSetting(function(s) { s.ocr.enabled = !s.ocr.enabled })
              }
            }

            SettingsSection { title: "Language"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Recognition language"
              description: "Uses English (eng) Tesseract language pack."
              disabled: !win.settings.ocr.enabled
              Text {
                text: win.hasLang("eng") ? "✓ English (eng)" : "✗ English (eng) missing"
                color: win.hasLang("eng") ? Commons.Color.accent : Commons.Color.urgent
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                font.weight: Font.Medium
              }
            }

            WarningBanner {
              visible: !win.hasLang("eng")
              width: parent.width
              message: "English language pack is not installed. Run: sudo dnf install tesseract-langpack-eng"
            }

            Item { width: 1; height: Style.space(4) }

            Text {
              text: "Installed packs: " + (win.installedOcrLangs.length > 0 ? win.installedOcrLangs.join(", ") : "none detected")
              color: Util.alpha(Commons.Color.menu.text, 0.5)
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.caption
            }
          }

          // ── APPEARANCE ──────────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Appearance Opacity Transparency Corner Radius Theme Accent Color Scrim Preset", "Appearance Theme", win.searchQuery)
              : win.activeCategory === "appearance"
            width: parent.width
            spacing: 0

            // Header row with title and backdrop mode pills
            Item {
              width: parent.width
              height: Style.space(34)

              Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "Appearance"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            // Compact Live Interactive Preview with High-Contrast Backdrops
            Rectangle {
              width: parent.width
              height: Style.space(136)
              radius: Math.max(6, Style.space(8))
              color: Util.alpha(Commons.Color.menu.text, 0.04)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.12)
              clip: true

              // 1. Wallpaper Backdrop: Vivid Sunset & Glowing Horizon
              Rectangle {
                anchors.fill: parent
                visible: win.previewBackdrop === "wallpaper"
                gradient: Gradient {
                  GradientStop { position: 0.0; color: "#ff5e62" }
                  GradientStop { position: 0.35; color: "#e056fd" }
                  GradientStop { position: 0.70; color: "#4834d4" }
                  GradientStop { position: 1.0; color: "#130f40" }
                }

                // Radiant sun circle behind overlay
                Rectangle {
                  width: Style.space(38)
                  height: width
                  radius: width / 2
                  color: "#f9ca24"
                  opacity: 0.9
                  anchors.right: parent.right
                  anchors.rightMargin: Style.space(32)
                  anchors.top: parent.top
                  anchors.topMargin: Style.space(10)
                }

                // Geometric landscape ground
                Rectangle {
                  anchors.bottom: parent.bottom
                  anchors.left: parent.left
                  anchors.right: parent.right
                  height: Style.space(22)
                  color: "#0a0a16"
                  opacity: 0.8
                }
              }

              // 2. Code Editor Backdrop: Syntax Highlighted Lines
              Rectangle {
                anchors.fill: parent
                visible: win.previewBackdrop === "code"
                color: "#181a1f"

                Column {
                  anchors.fill: parent
                  anchors.margins: Style.space(8)
                  spacing: Style.space(3)

                  Row {
                    spacing: Style.space(6)
                    Text { text: "1"; color: "#4b5263"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                    Text { text: "import { Clipora } from '@desktop/core';"; color: "#61afef"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                  }
                  Row {
                    spacing: Style.space(6)
                    Text { text: "2"; color: "#4b5263"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                    Text { text: "const theme = resolvePalette('nord');"; color: "#e5c07b"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                  }
                  Row {
                    spacing: Style.space(6)
                    Text { text: "3"; color: "#4b5263"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                    Text { text: "const overlay = new Window({ opacity: 0.85 });"; color: "#98c379"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                  }
                  Row {
                    spacing: Style.space(6)
                    Text { text: "4"; color: "#4b5263"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                    Text { text: "export default overlay.mount('#wayland-hud');"; color: "#c678dd"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                  }
                  Row {
                    spacing: Style.space(6)
                    Text { text: "5"; color: "#4b5263"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                    Text { text: "// Fast, reactive Wayland clipboard overlay"; color: "#5c6370"; font.family: "monospace"; font.pixelSize: Style.font.caption - 1 }
                  }
                }
              }

              // 3. Grid Backdrop: High-contrast Checkerboard for Transparency
              Canvas {
                id: checkerCanvas
                anchors.fill: parent
                visible: win.previewBackdrop === "checker"
                onPaint: {
                  var ctx = getContext("2d");
                  var sz = 14;
                  for (var x = 0; x < width; x += sz) {
                    for (var y = 0; y < height; y += sz) {
                      ctx.fillStyle = (((Math.floor(x / sz) + Math.floor(y / sz)) % 2) === 0) ? "#3e4451" : "#21252b";
                      ctx.fillRect(x, y, sz, sz);
                    }
                  }
                }
                onVisibleChanged: if (visible) requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
              }

              // Simulated Scrim Layer (desktop backdrop dimming)
              Rectangle {
                anchors.fill: parent
                color: Util.alpha(win.previewColors.scrim, (win.settings.appearance && win.settings.appearance.scrimOpacity !== undefined) ? win.settings.appearance.scrimOpacity : 0.45)
              }

              // Backdrop scenario switcher pills
              Row {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: Style.space(6)
                spacing: Style.space(4)
                z: 10

                Repeater {
                  model: [
                    { id: "wallpaper", label: "🌅 Sunset" },
                    { id: "code",      label: "💻 Code" },
                    { id: "checker",   label: "🏁 Grid" }
                  ]
                  Rectangle {
                    required property var modelData
                    readonly property bool isActive: win.previewBackdrop === modelData.id
                    width: modePillText.implicitWidth + Style.space(12)
                    height: Style.space(20)
                    radius: height / 2
                    color: isActive ? Util.alpha("#000000", 0.75) : Util.alpha("#000000", 0.4)
                    border.width: 1
                    border.color: isActive ? win.previewColors.accent : Util.alpha(Commons.Color.menu.text, 0.2)

                    Text {
                      id: modePillText
                      anchors.centerIn: parent
                      text: modelData.label
                      color: isActive ? win.previewColors.accent : Commons.Color.menu.text
                      font.family: Style.font.menuFamily
                      font.pixelSize: Style.font.caption - 1
                      font.weight: isActive ? Font.DemiBold : Font.Normal
                    }

                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: win.previewBackdrop = modelData.id
                    }
                  }
                }
              }

              // Mini Simulated Clipora Window Card
              Rectangle {
                id: miniCard
                width: Math.min(parent.width - Style.space(32), Style.space(380))
                height: Style.space(92)
                anchors.centerIn: parent
                radius: win.settings.appearance.cornerRadius
                color: Util.alpha(win.previewColors.card, win.settings.appearance.backgroundOpacity)
                border.width: 1
                border.color: Util.alpha(win.previewColors.border, 0.75)
                z: 5

                Column {
                  anchors.fill: parent
                  anchors.margins: Style.space(8)
                  spacing: Style.space(6)

                  // Mini search row
                  Rectangle {
                    width: parent.width
                    height: Style.space(22)
                    radius: Math.max(3, Style.space(4))
                    color: Util.alpha(win.previewColors.surface, 0.6)
                    border.width: 1
                    border.color: Util.alpha(win.previewColors.accent, 0.6)

                    Row {
                      anchors.fill: parent
                      anchors.leftMargin: Style.space(6)
                      anchors.rightMargin: Style.space(6)
                      spacing: Style.space(6)

                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "🔍"
                        font.pixelSize: Style.font.caption - 1
                      }

                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search clipboard history..."
                        color: Util.alpha(win.previewColors.text, 0.6)
                        font.family: Style.font.menuFamily
                        font.pixelSize: Style.font.caption - 1
                      }
                    }
                  }

                  // Mini selected row item
                  Rectangle {
                    width: parent.width
                    height: Style.space(26)
                    radius: Math.max(3, Style.space(4))
                    color: win.previewColors.selectedBg

                    Row {
                      anchors.fill: parent
                      anchors.leftMargin: Style.space(6)
                      anchors.rightMargin: Style.space(6)
                      spacing: Style.space(6)

                      Rectangle {
                        width: 3
                        height: parent.height - Style.space(6)
                        anchors.verticalCenter: parent.verticalCenter
                        radius: 1
                        color: win.previewColors.accent
                      }

                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "git clone https://github.com/example/clipora.git"
                        color: win.previewColors.text
                        font.family: Style.font.menuFamily
                        font.pixelSize: Style.font.caption
                        font.weight: Font.Medium
                        elide: Text.ElideRight
                        width: parent.width - Style.space(20)
                      }
                    }
                  }

                  // Mini normal row item
                  Rectangle {
                    width: parent.width
                    height: Style.space(20)
                    radius: Math.max(3, Style.space(4))
                    color: "transparent"

                    Row {
                      anchors.fill: parent
                      anchors.leftMargin: Style.space(6)
                      anchors.rightMargin: Style.space(6)
                      spacing: Style.space(6)

                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "★"
                        color: win.previewColors.accent
                        font.pixelSize: Style.font.caption - 1
                      }

                      Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "export CLIPORA_THEME=catppuccin"
                        color: Util.alpha(win.previewColors.text, 0.75)
                        font.family: Style.font.menuFamily
                        font.pixelSize: Style.font.caption
                        elide: Text.ElideRight
                        width: parent.width - Style.space(20)
                      }
                    }
                  }
                }
              }

              // Preview meta badge
              Rectangle {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: Style.space(6)
                height: Style.space(18)
                width: previewBadgeText.implicitWidth + Style.space(12)
                radius: height / 2
                color: Util.alpha("#000000", 0.65)
                border.width: 1
                border.color: Util.alpha(Commons.Color.menu.text, 0.15)
                z: 10

                Text {
                  id: previewBadgeText
                  anchors.centerIn: parent
                  text: win.previewColors.name + " • " + Math.round(win.settings.appearance.backgroundOpacity * 100) + "% Card • " + Math.round(((win.settings.appearance && win.settings.appearance.scrimOpacity !== undefined) ? win.settings.appearance.scrimOpacity : 0.45) * 100) + "% Scrim"
                  color: Commons.Color.menu.text
                  font.family: Style.font.menuFamily
                  font.pixelSize: Style.font.caption - 2
                }
              }
            }

            Item { width: 1; height: Style.space(6) }

            // ── GROUP 1: PALETTE & ACCENTS ────────────────────────────────
            SettingsSection { title: "Palette & Accents"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Color theme"
              description: "Active: " + win.previewColors.name + (win.settings.appearance.theme === "system" ? " (System Auto)" : "")
              SSegment {
                model: ThemeDefinitions.THEME_OPTIONS
                currentValue: win.settings.appearance.theme || "dark"
                onSelected: function(v) { win.mutateSetting(function(s) { s.appearance.theme = v }) }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Highlight tint"
              description: "Used for selected entries, active tabs, and focus indicators."
              Row {
                spacing: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter

                Repeater {
                  model: ThemeDefinitions.ACCENT_OPTIONS
                  Rectangle {
                    required property var modelData
                    readonly property bool isSelected: (win.settings.appearance.accentColor || "default") === modelData.val
                    width: Style.space(26)
                    height: Style.space(26)
                    radius: width / 2
                    color: modelData.val === "default" ? (win.previewColors.accent || "#89b4fa") : modelData.hex
                    border.width: isSelected ? 2 : 1
                    border.color: isSelected ? Commons.Color.menu.text : Util.alpha(Commons.Color.menu.text, 0.25)

                    Text {
                      visible: isSelected
                      anchors.centerIn: parent
                      text: "✓"
                      color: (modelData.val === "amber" || modelData.val === "light") ? "#000000" : "#ffffff"
                      font.pixelSize: Style.font.caption
                      font.weight: Font.Bold
                    }

                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: win.mutateSetting(function(s) { s.appearance.accentColor = modelData.val })
                    }
                  }
                }
              }
            }

            // ── GROUP 2: TRANSPARENCY & GEOMETRY ──────────────────────────
            SettingsSection { title: "Transparency & Geometry"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Card surface opacity"
              description: "Controls the background transparency of the clipboard window."
              SSlider {
                width: Style.space(180)
                min: 0.50
                max: 1.0
                step: 0.05
                value: win.settings.appearance.backgroundOpacity
                formatValue: function(v) { return Math.round(v * 100) + "%" }
                onMoved: function(v) { win.mutateSetting(function(s) { s.appearance.backgroundOpacity = v }) }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Backdrop dimming (scrim)"
              description: "Controls how much the desktop background is dimmed behind Clipora."
              SSlider {
                width: Style.space(180)
                min: 0.0
                max: 0.85
                step: 0.05
                value: (win.settings.appearance && win.settings.appearance.scrimOpacity !== undefined) ? win.settings.appearance.scrimOpacity : 0.45
                formatValue: function(v) { return Math.round(v * 100) + "%" }
                onMoved: function(v) { win.mutateSetting(function(s) { s.appearance.scrimOpacity = v }) }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Corner radius"
              description: "Controls the roundness of the clipboard overlay and elements."
              SSegment {
                model: [
                  { val: 0,  label: "0px" },
                  { val: 6,  label: "6px" },
                  { val: 12, label: "12px" },
                  { val: 18, label: "18px" },
                  { val: 24, label: "24px" }
                ]
                currentValue: win.settings.appearance.cornerRadius
                onSelected: function(v) { win.mutateSetting(function(s) { s.appearance.cornerRadius = v }) }
              }
            }
          }

          // ── WINDOW & LAYOUT ──────────────────────────────────────────────
          Column {
            visible: win.searchQuery
              ? SettingsStore.matchesSettingSearch("Window Layout Size Preset Width Height Editor Preview Pane Single Column", "Window Layout", win.searchQuery)
              : win.activeCategory === "layout"
            width: parent.width
            spacing: 0

            Item {
              width: parent.width
              height: Style.space(36)
              Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Window & Layout"
                color: Commons.Color.menu.selectedText
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.heading
                font.weight: Font.DemiBold
              }
            }

            // Proportional Layout Preview
            Rectangle {
              width: parent.width
              height: Style.space(128)
              radius: Style.space(8)
              color: Util.alpha(Commons.Color.menu.text, 0.03)
              border.width: Style.normalBorderWidth
              border.color: Util.alpha(Commons.Color.menu.text, 0.08)

              readonly property real previewScale: 0.105
              readonly property int previewW: Math.round(win.settings.appearance.windowWidth * previewScale)
              readonly property int previewH: Math.round(win.settings.appearance.windowHeight * previewScale)
              readonly property bool showPane: win.settings.appearance.showEditorPane !== false

              Rectangle {
                anchors.centerIn: parent
                width: Math.max(Style.space(44), parent.previewW)
                height: Math.max(Style.space(34), parent.previewH)
                radius: Math.min(Style.space(8), Math.max(2, Math.round(win.settings.appearance.cornerRadius * 0.4)))
                color: win.previewColors.card
                border.width: Style.normalBorderWidth
                border.color: Util.alpha(win.previewColors.accent, 0.55)
                clip: true

                Behavior on width { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }

                Row {
                  anchors.fill: parent
                  anchors.margins: Style.space(6)
                  spacing: Style.space(4)

                  // Left list pane wireframe
                  Rectangle {
                    width: parent.parent.parent.showPane ? (parent.width - parent.spacing) / 2 : parent.width
                    height: parent.height
                    radius: Style.space(3)
                    color: Util.alpha(win.previewColors.text, 0.06)

                    Column {
                      anchors.fill: parent
                      anchors.margins: Style.space(4)
                      spacing: Style.space(3)
                      Rectangle { width: parent.width * 0.72; height: Style.space(4); radius: 2; color: Util.alpha(win.previewColors.accent, 0.55) }
                      Rectangle { width: parent.width * 0.88; height: Style.space(3); radius: 1.5; color: Util.alpha(win.previewColors.text, 0.22) }
                      Rectangle { width: parent.width * 0.65; height: Style.space(3); radius: 1.5; color: Util.alpha(win.previewColors.text, 0.16) }
                    }
                  }

                  // Right editor/preview pane wireframe
                  Rectangle {
                    visible: parent.parent.parent.showPane
                    width: (parent.width - parent.spacing) / 2
                    height: parent.height
                    radius: Style.space(3)
                    color: Util.alpha(win.previewColors.text, 0.03)
                    border.width: 1
                    border.color: Util.alpha(win.previewColors.text, 0.12)

                    Text {
                      anchors.centerIn: parent
                      text: "Editor"
                      color: Util.alpha(win.previewColors.text, 0.45)
                      font.family: Style.font.menuFamily
                      font.pixelSize: Style.font.caption
                    }
                  }
                }
              }

              Text {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Style.space(8)
                text: win.settings.appearance.windowWidth + " × " + win.settings.appearance.windowHeight + " px • " + (win.settings.appearance.showEditorPane !== false ? "Two-pane" : "List only")
                color: Util.alpha(Commons.Color.menu.text, 0.5)
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.caption
              }
            }

            Item { width: 1; height: Style.space(8) }

            SettingsSection { title: "Overlay Dimensions"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Size preset"
              description: "Quickly switch clipboard overlay dimensions."
              SSegment {
                model: [
                  { val: "compact", label: "Compact" },
                  { val: "default", label: "Default" },
                  { val: "large",   label: "Large" },
                  { val: "custom",  label: "Custom" }
                ]
                currentValue: {
                  var w = win.settings.appearance.windowWidth
                  var h = win.settings.appearance.windowHeight
                  if (w === 640 && h === 460) return "compact"
                  if (w === 875 && h === 600) return "default"
                  if (w === 1100 && h === 720) return "large"
                  return "custom"
                }
                onSelected: function(v) {
                  if (v === "compact") {
                    win.mutateSetting(function(s) { s.appearance.windowWidth = 640; s.appearance.windowHeight = 460 })
                  } else if (v === "default") {
                    win.mutateSetting(function(s) { s.appearance.windowWidth = 875; s.appearance.windowHeight = 600 })
                  } else if (v === "large") {
                    win.mutateSetting(function(s) { s.appearance.windowWidth = 1100; s.appearance.windowHeight = 720 })
                  }
                }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Window width"
              description: "Horizontal width of the clipboard overlay (440–1400 px)."
              Row {
                spacing: Style.space(6)
                SSlider {
                  width: Style.space(210)
                  min: 440
                  max: 1400
                  step: 10
                  value: win.settings.appearance.windowWidth
                  formatValue: function(v) { return Math.round(v) + " px" }
                  onMoved: function(v) { win.mutateSetting(function(s) { s.appearance.windowWidth = Math.round(v) }) }
                }
                Rectangle {
                  width: Style.space(24); height: Style.space(24); radius: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  color: wDecMouse.containsMouse ? Util.alpha(Commons.Color.menu.text, 0.12) : Util.alpha(Commons.Color.menu.text, 0.06)
                  Text { anchors.centerIn: parent; text: "−"; color: Commons.Color.menu.text; font.pixelSize: Style.font.bodySmall }
                  MouseArea {
                    id: wDecMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: win.mutateSetting(function(s) { s.appearance.windowWidth = Math.max(440, s.appearance.windowWidth - 10) })
                  }
                }
                Rectangle {
                  width: Style.space(24); height: Style.space(24); radius: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  color: wIncMouse.containsMouse ? Util.alpha(Commons.Color.menu.text, 0.12) : Util.alpha(Commons.Color.menu.text, 0.06)
                  Text { anchors.centerIn: parent; text: "+"; color: Commons.Color.menu.text; font.pixelSize: Style.font.bodySmall }
                  MouseArea {
                    id: wIncMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: win.mutateSetting(function(s) { s.appearance.windowWidth = Math.min(1400, s.appearance.windowWidth + 10) })
                  }
                }
              }
            }

            SettingsRow {
              width: parent.width
              label: "Window height"
              description: "Vertical height of the clipboard overlay (340–1000 px)."
              Row {
                spacing: Style.space(6)
                SSlider {
                  width: Style.space(210)
                  min: 340
                  max: 1000
                  step: 10
                  value: win.settings.appearance.windowHeight
                  formatValue: function(v) { return Math.round(v) + " px" }
                  onMoved: function(v) { win.mutateSetting(function(s) { s.appearance.windowHeight = Math.round(v) }) }
                }
                Rectangle {
                  width: Style.space(24); height: Style.space(24); radius: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  color: hDecMouse.containsMouse ? Util.alpha(Commons.Color.menu.text, 0.12) : Util.alpha(Commons.Color.menu.text, 0.06)
                  Text { anchors.centerIn: parent; text: "−"; color: Commons.Color.menu.text; font.pixelSize: Style.font.bodySmall }
                  MouseArea {
                    id: hDecMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: win.mutateSetting(function(s) { s.appearance.windowHeight = Math.max(340, s.appearance.windowHeight - 10) })
                  }
                }
                Rectangle {
                  width: Style.space(24); height: Style.space(24); radius: Style.space(6)
                  anchors.verticalCenter: parent.verticalCenter
                  color: hIncMouse.containsMouse ? Util.alpha(Commons.Color.menu.text, 0.12) : Util.alpha(Commons.Color.menu.text, 0.06)
                  Text { anchors.centerIn: parent; text: "+"; color: Commons.Color.menu.text; font.pixelSize: Style.font.bodySmall }
                  MouseArea {
                    id: hIncMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: win.mutateSetting(function(s) { s.appearance.windowHeight = Math.min(1000, s.appearance.windowHeight + 10) })
                  }
                }
              }
            }

            SettingsSection { title: "Panes"; width: parent.width }

            SettingsRow {
              width: parent.width
              label: "Show preview & editor pane"
              description: "Display the right-side preview and text editor pane. Turn off for a compact single-column list."
              SSwitch {
                checked: win.settings.appearance.showEditorPane !== false
                onToggled: win.mutateSetting(function(s) { s.appearance.showEditorPane = !s.appearance.showEditorPane })
              }
            }
          }

          // Footer spacer
          Item { width: 1; height: Style.space(8) }
        }
      }
    }

    // ── SHORTCUT CONFLICT OVERRIDE MODAL ──────────────────────────────────
    Rectangle {
      visible: win.pendingOverride !== null
      anchors.fill: parent
      color: Util.alpha("#000000", 0.55)
      z: 50

      MouseArea {
        anchors.fill: parent
        onClicked: win.pendingOverride = null
      }

      Rectangle {
        width: Math.min(Style.space(420), parent.width - Style.space(48))
        height: overrideDialogCol.implicitHeight + Style.space(36)
        anchors.centerIn: parent
        radius: Math.max(8, Style.space(10))
        color: Commons.Color.menu.background
        border.width: 1
        border.color: Util.alpha(Commons.Color.warning, 0.5)

        MouseArea { anchors.fill: parent } // absorb clicks inside dialog

        Column {
          id: overrideDialogCol
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: Style.space(18)
          spacing: Style.space(12)

          Row {
            spacing: Style.space(8)
            Text {
              text: "⚠"
              color: Commons.Color.warning
              font.pixelSize: Style.font.heading
              anchors.verticalCenter: parent.verticalCenter
            }
            Text {
              text: "Shortcut Already Taken"
              color: Commons.Color.menu.selectedText
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.heading
              font.weight: Font.DemiBold
              anchors.verticalCenter: parent.verticalCenter
            }
          }

          Text {
            width: parent.width
            wrapMode: Text.WordWrap
            color: Util.alpha(Commons.Color.menu.text, 0.85)
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.body
            text: {
              if (!win.pendingOverride) return ""
              var lines = []
              for (var i = 0; i < win.pendingOverride.conflicts.length; i++) {
                lines.push("• " + win.pendingOverride.conflicts[i].label)
              }
              return win.pendingOverride.combo + " is already assigned to:\n" + lines.join("\n") +
                "\n\nOverride and assign " + win.pendingOverride.combo + " to \"" +
                win.actionLabelFor(win.pendingOverride.scope, win.pendingOverride.action) + "\"?"
            }
          }

          Row {
            anchors.right: parent.right
            spacing: Style.space(8)

            Rectangle {
              height: Style.space(30)
              width: cancelOvText.implicitWidth + Style.space(24)
              radius: Math.max(4, Style.space(5))
              color: cancelOvMouse.containsMouse
                ? Util.alpha(Commons.Color.menu.text, 0.14)
                : Util.alpha(Commons.Color.menu.text, 0.07)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.18)

              Text {
                id: cancelOvText
                anchors.centerIn: parent
                text: "Cancel"
                color: Commons.Color.menu.text
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
              }

              MouseArea {
                id: cancelOvMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.pendingOverride = null
              }
            }

            Rectangle {
              height: Style.space(30)
              width: confirmOvText.implicitWidth + Style.space(24)
              radius: Math.max(4, Style.space(5))
              color: confirmOvMouse.containsMouse
                ? Util.alpha(Commons.Color.warning, 0.28)
                : Util.alpha(Commons.Color.warning, 0.18)
              border.width: 1
              border.color: Util.alpha(Commons.Color.warning, 0.65)

              Text {
                id: confirmOvText
                anchors.centerIn: parent
                text: "Override"
                color: Commons.Color.warning
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                font.weight: Font.DemiBold
              }

              MouseArea {
                id: confirmOvMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.confirmOverride()
              }
            }
          }
        }
      }
    }

    // ── COSMIC CLEANUP WARNING CONFIRMATION MODAL ─────────────────────────
    Rectangle {
      visible: win.pendingCleanupConfirm !== null
      anchors.fill: parent
      color: Util.alpha("#000000", 0.6)
      z: 55

      MouseArea {
        anchors.fill: parent
        onClicked: win.pendingCleanupConfirm = null
      }

      Rectangle {
        width: Math.min(Style.space(480), parent.width - Style.space(48))
        height: confirmModalCol.implicitHeight + Style.space(40)
        anchors.centerIn: parent
        radius: Math.max(8, Style.space(10))
        color: Commons.Color.menu.background
        border.width: 1
        border.color: Util.alpha(Commons.Color.urgent, 0.5)

        MouseArea { anchors.fill: parent; onClicked: {} }

        Column {
          id: confirmModalCol
          anchors.top: parent.top
          anchors.left: parent.left
          anchors.right: parent.right
          anchors.margins: Style.space(20)
          spacing: Style.space(16)

          // Warning Badge & Dialog Title
          Row {
            width: parent.width
            spacing: Style.space(10)

            Rectangle {
              height: Style.space(24)
              width: warnBadgeText.implicitWidth + Style.space(12)
              radius: Style.space(4)
              color: Util.alpha(Commons.Color.urgent, 0.18)
              border.width: 1
              border.color: Util.alpha(Commons.Color.urgent, 0.5)
              anchors.verticalCenter: parent.verticalCenter

              Text {
                id: warnBadgeText
                anchors.centerIn: parent
                text: "⚠ Permanent Deletion"
                color: Commons.Color.urgent
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.caption
                font.weight: Font.DemiBold
              }
            }

            Text {
              anchors.verticalCenter: parent.verticalCenter
              text: win.pendingCleanupConfirm ? win.pendingCleanupConfirm.title : ""
              color: Commons.Color.menu.text
              font.family: Style.font.menuFamily
              font.pixelSize: Style.font.title
              font.weight: Font.Bold
            }
          }

          // Impact Callout Box
          Rectangle {
            width: parent.width
            height: impactCol.implicitHeight + Style.space(20)
            radius: Math.max(4, Style.space(6))
            color: Util.alpha(Commons.Color.urgent, 0.08)
            border.width: 1
            border.color: Util.alpha(Commons.Color.urgent, 0.25)

            Column {
              id: impactCol
              anchors.top: parent.top
              anchors.left: parent.left
              anchors.right: parent.right
              anchors.margins: Style.space(10)
              spacing: Style.space(6)

              Text {
                width: parent.width
                wrapMode: Text.WordWrap
                text: win.pendingCleanupConfirm ? win.pendingCleanupConfirm.description : ""
                color: Commons.Color.menu.text
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.body
                lineHeight: 1.2
              }

              Text {
                text: "✓ Pinned items will remain untouched."
                color: Commons.Color.accent
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                font.weight: Font.DemiBold
              }
            }
          }

          // Action Buttons (Cancel / Confirm)
          Row {
            anchors.right: parent.right
            spacing: Style.space(10)

            // Cancel Button [Esc]
            Rectangle {
              height: Style.space(34)
              width: cancelText.implicitWidth + Style.space(24)
              radius: Math.max(4, Style.space(5))
              color: cancelMouse.containsMouse ? Util.alpha(Commons.Color.menu.text, 0.12) : Util.alpha(Commons.Color.menu.text, 0.06)
              border.width: 1
              border.color: Util.alpha(Commons.Color.menu.text, 0.2)

              Text {
                id: cancelText
                anchors.centerIn: parent
                text: "Cancel [Esc]"
                color: Commons.Color.menu.text
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
              }

              MouseArea {
                id: cancelMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.pendingCleanupConfirm = null
              }
            }

            // Destructive Confirm Button [Enter]
            Rectangle {
              height: Style.space(34)
              width: confirmText.implicitWidth + Style.space(24)
              radius: Math.max(4, Style.space(5))
              color: confirmMouse.containsMouse ? Util.alpha(Commons.Color.urgent, 0.35) : Util.alpha(Commons.Color.urgent, 0.22)
              border.width: 1
              border.color: Util.alpha(Commons.Color.urgent, 0.7)

              Text {
                id: confirmText
                anchors.centerIn: parent
                text: (win.pendingCleanupConfirm ? win.pendingCleanupConfirm.confirmText : "Delete") + " [↵]"
                color: Commons.Color.urgent
                font.family: Style.font.menuFamily
                font.pixelSize: Style.font.bodySmall
                font.weight: Font.Bold
              }

              MouseArea {
                id: confirmMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.executePendingCleanup()
              }
            }
          }
        }
      }
    }
  }
}
