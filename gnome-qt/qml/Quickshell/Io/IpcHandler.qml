import QtQuick

QtObject {
  id: ipc
  property string target: ""

  Component.onCompleted: {
    if (typeof _cliporaHost !== "undefined") {
      _cliporaHost.registerIpcHandler(ipc)
    }
  }
}
