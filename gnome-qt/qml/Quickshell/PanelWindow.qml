import QtQuick
import QtQuick.Window

Window {
  id: win
  property var screen: null
  property int exclusionMode: 0
  property var mask: null
  readonly property bool backingWindowVisible: visible

  readonly property PanelAnchors anchors: PanelAnchors {}
  readonly property PanelMargins margins: PanelMargins {}

  flags: Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
  color: "transparent"
  x: screen ? screen.x : 0
  y: screen ? screen.y : 0
  width: screen ? screen.width : 1280
  height: screen ? screen.height : 800

  onVisibleChanged: {
    if (visible) win.requestActivate()
  }
}
