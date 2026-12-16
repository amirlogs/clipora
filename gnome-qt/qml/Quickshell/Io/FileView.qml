import QtQuick

QtObject {
  id: fv
  property string path: ""
  property bool watchChanges: false
  property bool printErrors: true
  property bool preload: false
  property bool blockLoading: false
  property bool blockAllReads: false
  property bool blockWrites: false
  property bool atomicWrites: false
  property string _cachedText: ""
  property bool _loadedOnce: false
  property bool _loading: false

  signal loaded()
  signal loadFailed(int error)
  signal saveFailed(int error)
  signal fileChanged()

  function text() {
    if (!_loadedOnce && !_loading && path && typeof _cliporaHost !== "undefined") {
      reload()
    }
    return _cachedText
  }

  function setText(newText) {
    _cachedText = String(newText || "")
    if (path && typeof _cliporaHost !== "undefined") {
      var ok = _cliporaHost.writeFile(path, _cachedText)
      if (!ok) saveFailed(1)
    }
  }

  function reload() {
    if (!path || typeof _cliporaHost === "undefined" || _loading) return
    _loading = true
    var res = _cliporaHost.readFile(path)
    _loadedOnce = true
    _loading = false
    if (res.ok) {
      _cachedText = res.text
      loaded()
    } else {
      loadFailed(1)
    }
  }

  onPathChanged: {
    if (path && typeof _cliporaHost !== "undefined") {
      if (watchChanges) _cliporaHost.watchFile(path)
      Qt.callLater(reload)
    }
  }

  onWatchChangesChanged: {
    if (path && watchChanges && typeof _cliporaHost !== "undefined") {
      _cliporaHost.watchFile(path)
    }
  }

  Component.onCompleted: {
    if (typeof _cliporaHost !== "undefined") {
      _cliporaHost.watchedFileChanged.connect(function(changedPath) {
        if (changedPath === fv.path) {
          fv.fileChanged()
        }
      })
      if (path) {
        if (watchChanges) _cliporaHost.watchFile(path)
        Qt.callLater(reload)
      }
    }
  }
}
