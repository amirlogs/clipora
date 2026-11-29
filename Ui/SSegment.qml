import QtQuick
import qs.Commons as Commons
import qs.Commons

// Segmented exclusive-choice control (COSMIC / Pill style).
// model: array of { val, label }
// currentValue: the selected val
// signal selected(val)
Item {
  id: root

  property var model: []
  property var currentValue: null
  signal selected(var val)

  implicitHeight: Style.space(32)
  implicitWidth: track.implicitWidth
  width: implicitWidth
  height: implicitHeight

  Rectangle {
    id: track
    anchors.fill: parent
    radius: Math.max(6, Style.space(6))
    color: Util.alpha(Commons.Color.foreground, 0.06)
    border.width: 1
    border.color: Util.alpha(Commons.Color.foreground, 0.14)
    implicitWidth: row.implicitWidth + Style.space(6)

    Row {
      id: row
      anchors.fill: parent
      anchors.margins: Style.space(3)
      spacing: 0

      Repeater {
        model: root.model
        delegate: Item {
          required property var modelData
          required property int index

          readonly property bool isActive: root.currentValue === modelData.val
          readonly property bool nextIsActive: (index + 1 < root.model.length) && (root.currentValue === root.model[index + 1].val)

          width: segText.implicitWidth + Style.space(20)
          height: row.height

          // Floating active pill or subtle hover surface
          Rectangle {
            anchors.fill: parent
            radius: Math.max(4, Style.space(4))
            color: isActive
              ? Util.alpha(Commons.Color.accent, 0.22)
              : (segMouse.containsMouse ? Util.alpha(Commons.Color.foreground, 0.08) : "transparent")
            border.width: isActive ? 1 : 0
            border.color: isActive ? Util.alpha(Commons.Color.accent, 0.55) : "transparent"
          }

          // Inset hairline divider between adjacent inactive segments
          Rectangle {
            visible: !isActive && !nextIsActive && (index < root.model.length - 1)
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 1
            height: Math.max(Style.space(12), parent.height - Style.space(10))
            color: Util.alpha(Commons.Color.foreground, 0.15)
          }

          Text {
            id: segText
            anchors.centerIn: parent
            text: modelData.label
            color: isActive ? Commons.Color.accent : Commons.Color.foreground
            opacity: isActive ? 1.0 : (segMouse.containsMouse ? 0.9 : 0.65)
            font.family: Style.font.menuFamily
            font.pixelSize: Style.font.bodySmall
            font.weight: isActive ? Font.DemiBold : Font.Normal
          }

          MouseArea {
            id: segMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.selected(modelData.val)
          }
        }
      }
    }
  }
}
