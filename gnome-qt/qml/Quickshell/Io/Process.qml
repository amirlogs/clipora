import QtQuick

QtObject {
  id: proc
  property var command: []
  property bool running: false
  property var stdout: null
  property var stderr: null
  property string _procId: ""

  signal exited(int exitCode, int exitStatus)

  Component.onCompleted: {
    _procId = "proc_" + Math.random().toString(36).slice(2)
    if (typeof _cliporaHost !== "undefined") {
      _cliporaHost.processFinished.connect(function(pid, code, outText, errText) {
        if (pid !== proc._procId) return
        if (proc.stdout) {
          proc.stdout.text = outText
          proc.stdout.streamFinished()
        }
        if (proc.stderr) {
          proc.stderr.text = errText
          proc.stderr.streamFinished()
        }
        proc.running = false
        proc.exited(code, 0)
      })
    }
    if (running && command && command.length > 0) {
      _launch()
    }
  }

  onRunningChanged: {
    if (running && command && command.length > 0) {
      _launch()
    }
  }

  function _launch() {
    if (typeof _cliporaHost !== "undefined") {
      _cliporaHost.runProcess(_procId, command)
    } else {
      running = false
    }
  }
}
