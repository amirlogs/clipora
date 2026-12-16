import QtQuick

QtObject {
  id: collector
  property string text: ""
  property bool waitForEnd: true
  signal streamFinished()
}
