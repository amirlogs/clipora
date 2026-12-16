import QtQuick

QtObject {
  id: parser
  property string text: ""
  signal read(string data)
}
