import QtQuick
import QtQuick.Window

Window {
  id: win
  property int implicitWidth: 760
  property int implicitHeight: 620
  width: implicitWidth
  height: implicitHeight
  flags: Qt.Window

  onVisibleChanged: {
    if (visible) win.requestActivate()
  }
}
