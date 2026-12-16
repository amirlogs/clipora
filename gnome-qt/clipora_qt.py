#!/usr/bin/env python3
import os
import sys
import subprocess
from pathlib import Path

from PyQt6.QtCore import (
    QObject,
    QUrl,
    QFileSystemWatcher,
    QProcess,
    QMetaObject,
    Qt,
    pyqtSignal,
    pyqtSlot,
    pyqtProperty,
    pyqtClassInfo,
)
from PyQt6.QtWidgets import QApplication
from PyQt6.QtQml import QQmlApplicationEngine, qmlRegisterSingletonInstance, qmlRegisterType
from PyQt6.QtDBus import (
    QDBusConnection,
    QDBusInterface,
    QDBusAbstractAdaptor,
    QDBusMessage,
)

APP_BUS_NAME = "io.github.amirlogs.CliporaApp"
APP_OBJECT_PATH = "/io/github/amirlogs/CliporaApp"
APP_IFACE = "io.github.amirlogs.CliporaApp"

BRIDGE_BUS_NAME = "io.github.amirlogs.CliporaBridge"
BRIDGE_OBJECT_PATH = "/io/github/amirlogs/CliporaBridge"
BRIDGE_IFACE = "io.github.amirlogs.CliporaBridge"


@pyqtClassInfo("D-Bus Interface", APP_IFACE)
class CliporaDbusAdaptor(QDBusAbstractAdaptor):
    def __init__(self, host):
        super().__init__(host)
        self._host = host

    @pyqtSlot()
    def Toggle(self):
        self._host.invoke_ipc("toggle")

    @pyqtSlot()
    def Open(self):
        self._host.invoke_ipc("open")

    @pyqtSlot()
    def Close(self):
        self._host.invoke_ipc("close")

    @pyqtSlot()
    def OpenSettings(self):
        self._host.invoke_ipc("openSettings")

    @pyqtSlot()
    def StartOcr(self):
        self._host.invoke_ipc("startOcr")

    @pyqtSlot(result=str)
    def Status(self):
        return self._host.invoke_ipc("status") or "closed"


class CliporaHost(QObject):
    processFinished = pyqtSignal(str, int, str, str)
    watchedFileChanged = pyqtSignal(str)

    def __init__(self, app, root_dir):
        super().__init__()
        self._app = app
        self._root_dir = Path(root_dir)
        self._ipc_handler = None
        self._processes = {}
        self._watcher = QFileSystemWatcher(self)
        self._watcher.fileChanged.connect(self._on_file_changed)
        self._watched_paths = set()
        self._bridge_iface = QDBusInterface(
            BRIDGE_BUS_NAME,
            BRIDGE_OBJECT_PATH,
            BRIDGE_IFACE,
            QDBusConnection.sessionBus(),
            self,
        )

        # Listen for HistoryChanged DBus signal from GNOME Shell extension
        QDBusConnection.sessionBus().connect(
            BRIDGE_BUS_NAME,
            BRIDGE_OBJECT_PATH,
            BRIDGE_IFACE,
            "HistoryChanged",
            self._on_bridge_history_changed,
        )

    @pyqtSlot()
    def _on_bridge_history_changed(self):
        hist_path = str(Path.home() / ".local/state/clipora/clipboard-history.json")
        self.watchedFileChanged.emit(hist_path)

    def _on_file_changed(self, path):
        self.watchedFileChanged.emit(path)
        if path in self._watched_paths and os.path.exists(path):
            if path not in self._watcher.files():
                self._watcher.addPath(path)

    @pyqtSlot(str, result=str)
    def env(self, name):
        if name == "CLIPORA_PATH" and not os.environ.get("CLIPORA_PATH"):
            return str(self._root_dir)
        return os.environ.get(name, "")

    @pyqtSlot(result="QVariantList")
    def screens(self):
        result = []
        for s in self._app.screens():
            g = s.geometry()
            result.append({
                "name": s.name(),
                "x": g.x(),
                "y": g.y(),
                "width": g.width(),
                "height": g.height(),
            })
        return result

    @pyqtSlot(str, result="QVariantMap")
    def readFile(self, path):
        try:
            with open(path, "r", encoding="utf-8") as f:
                return {"ok": True, "text": f.read()}
        except Exception:
            return {"ok": False, "text": ""}

    @pyqtSlot(str, str, result=bool)
    def writeFile(self, path, text):
        try:
            p = Path(path)
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text, encoding="utf-8")
            return True
        except Exception as e:
            print(f"[CliporaQt] writeFile failed for {path}: {e}", file=sys.stderr)
            return False

    @pyqtSlot(str)
    def watchFile(self, path):
        self._watched_paths.add(path)
        if os.path.exists(path) and path not in self._watcher.files():
            self._watcher.addPath(path)

    @pyqtSlot("QVariant")
    def registerIpcHandler(self, handler):
        self._ipc_handler = handler

    def invoke_ipc(self, method_name):
        if not self._ipc_handler:
            return ""
        try:
            fn = getattr(self._ipc_handler, method_name, None)
            if callable(fn):
                ret = fn()
                return str(ret) if ret is not None else ""
            ret = QMetaObject.invokeMethod(
                self._ipc_handler,
                method_name,
                Qt.ConnectionType.DirectConnection,
            )
            return str(ret) if ret is not None else ""
        except Exception as e:
            print(f"[CliporaQt] IPC call {method_name} failed: {e}", file=sys.stderr)
            return ""

    @pyqtSlot("QVariantList")
    def execDetached(self, cmd):
        args = [str(x) for x in (cmd or [])]
        if not args:
            return
        prog = os.path.basename(args[0])
        if prog == "clipora-paste-text":
            self._handle_paste_text(args[1:])
            return
        if prog == "clipora-paste-file":
            self._handle_paste_file(args[1:])
            return
        try:
            subprocess.Popen(args, start_new_session=True)
        except Exception as e:
            print(f"[CliporaQt] execDetached failed: {e}", file=sys.stderr)

    def _handle_paste_text(self, args):
        copy_only = "--copy-only" in args
        idx = 0
        if "--history-index" in args:
            try:
                i = args.index("--history-index")
                idx = int(args[i + 1])
            except Exception:
                idx = 0
        # Read entry text from clipboard-history.json
        try:
            import json
            hist_file = Path.home() / ".local/state/clipora/clipboard-history.json"
            data = json.loads(hist_file.read_text(encoding="utf-8"))
            entries = data.get("entries", data) if isinstance(data, dict) else data
            entry = entries[idx]
            text = entry.get("text", "")
            self._bridge_set_text(text)
            if not copy_only:
                self._bridge_paste()
        except Exception as e:
            print(f"[CliporaQt] paste-text fallback failed: {e}", file=sys.stderr)

    def _handle_paste_file(self, args):
        copy_only = "--copy-only" in args
        clean = [a for a in args if a != "--copy-only"]
        if len(clean) >= 2:
            mime, path = clean[0], clean[1]
            if self._bridge_iface.isValid():
                self._bridge_iface.call("SetImage", path, mime)
                if not copy_only:
                    self._bridge_paste()

    def _bridge_set_text(self, text):
        if self._bridge_iface.isValid():
            self._bridge_iface.call("SetText", text)
        else:
            self._app.clipboard().setText(text)

    def _bridge_paste(self):
        if self._bridge_iface.isValid():
            self._bridge_iface.call("Paste")

    @pyqtSlot(str, "QVariantList")
    def runProcess(self, proc_id, cmd):
        args = [str(x) for x in (cmd or [])]
        if not args:
            self.processFinished.emit(proc_id, 1, "", "Empty command")
            return

        # On GNOME Wayland, wl-paste --watch (with or without setpriv) is handled by the GNOME Shell bridge extension
        if any(os.path.basename(a) == "wl-paste" for a in args) and "--watch" in args:
            return

        # Route GNOME region screenshot OCR through Shell bridge
        if os.path.basename(args[0]) == "clipora-ocr" and "--region" in args:
            self._run_gnome_region_ocr(proc_id, args)
            return

        proc = QProcess(self)
        self._processes[proc_id] = proc

        def _done(code, _status, p=proc, pid=proc_id):
            try:
                out = bytes(p.readAllStandardOutput()).decode("utf-8", errors="replace")
                err = bytes(p.readAllStandardError()).decode("utf-8", errors="replace")
                p.deleteLater()
            except RuntimeError:
                out, err = "", ""
            self._processes.pop(pid, None)
            self.processFinished.emit(pid, int(code), out, err)

        proc.finished.connect(_done)
        proc.start(args[0], args[1:])

    def _run_gnome_region_ocr(self, proc_id, args):
        if self._bridge_iface.isValid():
            reply = self._bridge_iface.call("CaptureScreenRegion")
            img_path = reply.arguments()[0] if reply.arguments() else ""
            if not img_path:
                self.processFinished.emit(proc_id, 1, "", "Cancelled")
                return
            ocr_bin = str(self._root_dir / "bin" / "clipora-ocr")
            new_args = [ocr_bin, "--image", img_path]
            if "--lang" in args:
                i = args.index("--lang")
                if i + 1 < len(args):
                    new_args.extend(["--lang", args[i + 1]])
            self.runProcess(proc_id, new_args)
        else:
            self.processFinished.emit(proc_id, 1, "", "GNOME Shell bridge not active")


def try_forward_to_running(action):
    bus = QDBusConnection.sessionBus()
    iface = QDBusInterface(APP_BUS_NAME, APP_OBJECT_PATH, APP_IFACE, bus)
    if not iface.isValid():
        return False
    method_map = {
        "toggle": "Toggle",
        "open": "Open",
        "close": "Close",
        "settings": "OpenSettings",
        "open-settings": "OpenSettings",
        "ocr": "StartOcr",
        "open-ocr": "StartOcr",
        "status": "Status",
    }
    m = method_map.get(action, "Toggle")
    reply = iface.call(m)
    if action == "status" and reply.arguments():
        print(reply.arguments()[0])
    return True


class ExclusionModeSingleton(QObject):
    @pyqtProperty(int, constant=True)
    def Ignore(self):
        return 0

    @pyqtProperty(int, constant=True)
    def Normal(self):
        return 1


class WlrLayerSingleton(QObject):
    @pyqtProperty(int, constant=True)
    def Background(self):
        return 0

    @pyqtProperty(int, constant=True)
    def Bottom(self):
        return 1

    @pyqtProperty(int, constant=True)
    def Top(self):
        return 2

    @pyqtProperty(int, constant=True)
    def Overlay(self):
        return 3


class WlrKeyboardFocusSingleton(QObject):
    @pyqtProperty(int, constant=True)
    def None_(self):
        return 0

    @pyqtProperty(int, constant=True)
    def Exclusive(self):
        return 1

    @pyqtProperty(int, constant=True)
    def OnDemand(self):
        return 2


_ATTACHED_REFS = []


class WlrLayershellAttached(QObject):
    def __init__(self, parent=None):
        super().__init__(parent)
        _ATTACHED_REFS.append(self)
        self._layer = 3
        self._keyboard_focus = 1
        self._namespace = "clipora"

    @pyqtProperty(int)
    def layer(self):
        return self._layer

    @layer.setter
    def layer(self, v):
        self._layer = v

    @pyqtProperty(int)
    def keyboardFocus(self):
        return self._keyboard_focus

    @keyboardFocus.setter
    def keyboardFocus(self, v):
        self._keyboard_focus = v

    @pyqtProperty(str)
    def namespace(self):
        return self._namespace

    @namespace.setter
    def namespace(self, v):
        self._namespace = v


class WlrLayershell(QObject):
    pass


def main():
    action = sys.argv[1] if len(sys.argv) > 1 else "toggle"
    if action != "--daemon" and try_forward_to_running(action):
        sys.exit(0)

    root_dir = Path(__file__).resolve().parent.parent
    os.environ.setdefault("CLIPORA_PATH", str(root_dir))

    app = QApplication(sys.argv)
    app.setApplicationName("Clipora")
    app.setQuitOnLastWindowClosed(False)

    host = CliporaHost(app, root_dir)
    adaptor = CliporaDbusAdaptor(host)
    bus = QDBusConnection.sessionBus()
    bus.registerObject(APP_OBJECT_PATH, host)
    bus.registerService(APP_BUS_NAME)

    engine = QQmlApplicationEngine()
    excl_singleton = ExclusionModeSingleton()
    layer_singleton = WlrLayerSingleton()
    focus_singleton = WlrKeyboardFocusSingleton()
    qmlRegisterSingletonInstance("Quickshell", 1, 0, "ExclusionMode", excl_singleton)
    qmlRegisterSingletonInstance("Quickshell.Wayland", 1, 0, "WlrLayer", layer_singleton)
    qmlRegisterSingletonInstance("Quickshell.Wayland", 1, 0, "WlrKeyboardFocus", focus_singleton)
    qmlRegisterType(WlrLayershell, "Quickshell.Wayland", 1, 0, "WlrLayershell", attachedProperties=WlrLayershellAttached)
    engine.addImportPath(str(root_dir / "gnome-qt" / "qml"))
    engine.addImportPath(str(root_dir))
    engine.rootContext().setContextProperty("_cliporaHost", host)

    main_qml = root_dir / "main.qml"
    engine.load(QUrl.fromLocalFile(str(main_qml)))
    if not engine.rootObjects():
        print("[CliporaQt] Failed to load main.qml", file=sys.stderr)
        sys.exit(1)

    if action in ("toggle", "open", "settings", "open-settings", "ocr", "open-ocr"):
        try_forward_to_running(action)

    sys.exit(app.exec())


if __name__ == "__main__":
    main()
