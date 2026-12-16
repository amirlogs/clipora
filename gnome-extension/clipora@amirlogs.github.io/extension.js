import { Extension, gettext as _ } from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PanelMenu from 'resource:///org/gnome/shell/ui/panelMenu.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import St from 'gi://St';
import Clutter from 'gi://Clutter';
import GObject from 'gi://GObject';
import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import Meta from 'gi://Meta';
import Shell from 'gi://Shell';

import * as ClipboardHistory from './core/ClipboardHistory.js';
import * as SettingsStore from './core/SettingsStore.js';

const BRIDGE_IFACE = `
<node>
  <interface name="io.github.amirlogs.CliporaBridge">
    <method name="SetText">
      <arg type="s" direction="in" name="text"/>
    </method>
    <method name="SetImage">
      <arg type="s" direction="in" name="path"/>
      <arg type="s" direction="in" name="mime"/>
    </method>
    <method name="Paste"/>
    <method name="CaptureScreenRegion">
      <arg type="s" direction="out" name="path"/>
    </method>
    <signal name="HistoryChanged"/>
  </interface>
</node>`;

const APP_BUS_NAME = 'io.github.amirlogs.CliporaApp';
const APP_OBJECT_PATH = '/io/github/amirlogs/CliporaApp';
const APP_IFACE = 'io.github.amirlogs.CliporaApp';

const CliporaIndicator = GObject.registerClass(
class CliporaIndicator extends PanelMenu.Button {
  _init(extension) {
    super._init(0.5, 'Clipora');
    this._extension = extension;

    const icon = new St.Icon({
      icon_name: 'edit-paste-symbolic',
      style_class: 'system-status-icon',
    });
    this.add_child(icon);

    const openItem = new PopupMenu.PopupMenuItem(_('Open Clipora'));
    openItem.connect('activate', () => this._extension.callAppAction('Toggle'));
    this.menu.addMenuItem(openItem);

    const ocrItem = new PopupMenu.PopupMenuItem(_('Screen OCR'));
    ocrItem.connect('activate', () => this._extension.callAppAction('StartOcr'));
    this.menu.addMenuItem(ocrItem);

    const settingsItem = new PopupMenu.PopupMenuItem(_('Settings'));
    settingsItem.connect('activate', () => this._extension.callAppAction('OpenSettings'));
    this.menu.addMenuItem(settingsItem);

    this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

    const extPrefsItem = new PopupMenu.PopupMenuItem(_('GNOME Shortcut Settings'));
    extPrefsItem.connect('activate', () => this._extension.openPreferences());
    this.menu.addMenuItem(extPrefsItem);
  }
});

export default class CliporaExtension extends Extension {
  enable() {
    console.log('[Clipora] Enabling GNOME Shell bridge extension');

    this._settings = this.getSettings();
    this._stateDir = GLib.build_filenamev([GLib.get_user_state_dir(), 'clipora']);
    this._historyPath = GLib.build_filenamev([this._stateDir, 'clipboard-history.json']);
    this._imagesDir = GLib.build_filenamev([this._stateDir, 'clipboard-images']);
    this._appSettingsPath = GLib.build_filenamev([GLib.get_user_config_dir(), 'clipora', 'settings.json']);

    this._selfWriteSkip = false;
    this._pasteTimeoutId = 0;
    this._spawnTimeoutId = 0;
    this._settingsSignalIds = [];
    this._virtualKeyboard = null;
    this.history = [];

    this._loadHistory();

    this._indicator = new CliporaIndicator(this);
    Main.panel.addToStatusArea(this.uuid, this._indicator);

    this._exportBridgeDbus();
    this._bindShortcut();
    this._bindSelectionWatcher();

    this._settingsSignalIds.push(
      this._settings.connect('changed::toggle-shortcut', () => {
        Main.wm.removeKeybinding('toggle-shortcut');
        this._bindShortcut();
      })
    );
  }

  disable() {
    console.log('[Clipora] Disabling GNOME Shell bridge extension');

    if (this._pasteTimeoutId) {
      GLib.source_remove(this._pasteTimeoutId);
      this._pasteTimeoutId = 0;
    }
    if (this._spawnTimeoutId) {
      GLib.source_remove(this._spawnTimeoutId);
      this._spawnTimeoutId = 0;
    }

    if (this._selectionId) {
      global.display.get_selection().disconnect(this._selectionId);
      this._selectionId = null;
    }

    for (const id of this._settingsSignalIds) {
      if (this._settings) this._settings.disconnect(id);
    }
    this._settingsSignalIds = [];

    Main.wm.removeKeybinding('toggle-shortcut');

    if (this._dbusImpl) {
      this._dbusImpl.unexport();
      this._dbusImpl = null;
    }
    if (this._dbusNameId) {
      Gio.bus_unown_name(this._dbusNameId);
      this._dbusNameId = 0;
    }

    if (this._indicator) {
      this._indicator.destroy();
      this._indicator = null;
    }

    this._virtualKeyboard = null;
    this._settings = null;
    this.history = [];
  }

  _exportBridgeDbus() {
    this._dbusImpl = Gio.DBusExportedObject.wrapJSObject(BRIDGE_IFACE, this);
    this._dbusImpl.export(Gio.DBus.session, '/io/github/amirlogs/CliporaBridge');
    this._dbusNameId = Gio.bus_own_name(
      Gio.BusType.SESSION,
      'io.github.amirlogs.CliporaBridge',
      Gio.BusNameOwnerFlags.REPLACE,
      null,
      null,
      null
    );
  }

  // DBus methods exposed to gnome-app
  SetText(text) {
    this._selfWriteSkip = true;
    St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, String(text || ''));
  }

  SetImage(path, mime) {
    if (!path || !GLib.file_test(path, GLib.FileTest.EXISTS)) return;
    try {
      const [ok, bytes] = GLib.file_get_contents(path);
      if (ok && bytes) {
        this._selfWriteSkip = true;
        St.Clipboard.get_default().set_content(
          St.ClipboardType.CLIPBOARD,
          mime || 'image/png',
          new GLib.Bytes(bytes)
        );
      }
    } catch (err) {
      this._selfWriteSkip = false;
      console.warn(`[Clipora] SetImage failed: ${err.message}`);
    }
  }

  Paste() {
    if (this._pasteTimeoutId) {
      GLib.source_remove(this._pasteTimeoutId);
      this._pasteTimeoutId = 0;
    }

    this._pasteTimeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 110, () => {
      this._pasteTimeoutId = 0;
      try {
        if (!this._virtualKeyboard) {
          const seat = Clutter.get_default_backend().get_default_seat();
          this._virtualKeyboard = seat.create_virtual_device(Clutter.InputDeviceType.KEYBOARD_DEVICE);
        }
        const now = Clutter.get_current_event_time();
        this._virtualKeyboard.notify_keyval(now, Clutter.KEY_Control_L, Clutter.KeyState.PRESSED);
        this._virtualKeyboard.notify_keyval(now + 10, Clutter.KEY_v, Clutter.KeyState.PRESSED);
        this._virtualKeyboard.notify_keyval(now + 20, Clutter.KEY_v, Clutter.KeyState.RELEASED);
        this._virtualKeyboard.notify_keyval(now + 30, Clutter.KEY_Control_L, Clutter.KeyState.RELEASED);
      } catch (err) {
        console.warn(`[Clipora] Virtual paste failed: ${err.message}`);
      }
      return GLib.SOURCE_REMOVE;
    });
  }

  CaptureScreenRegionAsync(_params, invocation) {
    try {
      const screenshot = new Shell.Screenshot();
      const outPath = GLib.build_filenamev([GLib.get_tmp_dir(), `clipora-ocr-${Date.now()}.png`]);
      // Use GNOME Shell Screenshot SelectArea via DBus for interactive region selection
      Gio.DBus.session.call(
        'org.gnome.Shell.Screenshot',
        '/org/gnome/Shell/Screenshot',
        'org.gnome.Shell.Screenshot',
        'SelectArea',
        null,
        null,
        Gio.DBusCallFlags.NONE,
        -1,
        null,
        (conn, res) => {
          try {
            const areaVariant = conn.call_finish(res);
            const [x, y, width, height] = areaVariant.deep_unpack();
            if (width <= 0 || height <= 0) {
              invocation.return_value(new GLib.Variant('(s)', ['']));
              return;
            }
            const file = Gio.File.new_for_path(outPath);
            const stream = file.replace(null, false, Gio.FileCreateFlags.REPLACE_DESTINATION, null);
            screenshot.screenshot_area(x, y, width, height, stream, (obj, sRes) => {
              try {
                obj.screenshot_area_finish(sRes);
                stream.close(null);
                invocation.return_value(new GLib.Variant('(s)', [outPath]));
              } catch (e) {
                console.warn(`[Clipora] screenshot_area failed: ${e.message}`);
                invocation.return_value(new GLib.Variant('(s)', ['']));
              }
            });
          } catch (e) {
            // Cancelled by Esc
            invocation.return_value(new GLib.Variant('(s)', ['']));
          }
        }
      );
    } catch (err) {
      console.warn(`[Clipora] CaptureScreenRegion failed: ${err.message}`);
      invocation.return_value(new GLib.Variant('(s)', ['']));
    }
  }

  _resolveAppScript() {
    const candidates = [
      GLib.build_filenamev([GLib.get_user_data_dir(), 'clipora', 'gnome-qt', 'clipora_qt.py']),
      GLib.build_filenamev([this.path, '..', '..', 'gnome-qt', 'clipora_qt.py']),
      GLib.build_filenamev([GLib.get_home_dir(), 'project', 'clipora', 'gnome-qt', 'clipora_qt.py']),
    ];
    for (const p of candidates) {
      if (GLib.file_test(p, GLib.FileTest.EXISTS)) return p;
    }
    return null;
  }

  callAppAction(methodName) {
    Gio.DBus.session.call(
      APP_BUS_NAME,
      APP_OBJECT_PATH,
      APP_IFACE,
      methodName,
      null,
      null,
      Gio.DBusCallFlags.NO_AUTO_START,
      2000,
      null,
      (conn, res) => {
        try {
          conn.call_finish(res);
        } catch (_err) {
          // App not running yet; spawn it and retry once
          const scriptPath = this._resolveAppScript();
          if (!scriptPath) {
            Main.notify('Clipora', _('Clipora Qt6 QML host not found. Re-run scripts/install.sh.'));
            return;
          }
          try {
            GLib.spawn_async(
              null,
              ['python3', scriptPath, '--daemon'],
              null,
              GLib.SpawnFlags.SEARCH_PATH,
              null
            );
            if (this._spawnTimeoutId) GLib.source_remove(this._spawnTimeoutId);
            this._spawnTimeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 650, () => {
              this._spawnTimeoutId = 0;
              Gio.DBus.session.call(
                APP_BUS_NAME,
                APP_OBJECT_PATH,
                APP_IFACE,
                methodName,
                null,
                null,
                Gio.DBusCallFlags.NONE,
                2000,
                null,
                null
              );
              return GLib.SOURCE_REMOVE;
            });
          } catch (spawnErr) {
            console.error(`[Clipora] Failed to launch Qt6 QML host: ${spawnErr.message}`);
          }
        }
      }
    );
  }

  _bindShortcut() {
    if (!this._settings) return;
    const bindings = this._settings.get_strv('toggle-shortcut');
    if (!bindings || bindings.length === 0) return;

    try {
      Main.wm.addKeybinding(
        'toggle-shortcut',
        this._settings,
        Meta.KeyBindingFlags.IGNORE_AUTOREPEAT,
        Shell.ActionMode.NORMAL | Shell.ActionMode.OVERVIEW | Shell.ActionMode.POPUP,
        () => this.callAppAction('Toggle')
      );
    } catch (err) {
      console.warn(`[Clipora] Could not bind shortcut ${bindings[0]}: ${err.message}`);
    }
  }

  _bindSelectionWatcher() {
    try {
      const selection = global.display.get_selection();
      this._selectionId = selection.connect('owner-changed', (_sel, type, source) => {
        if (type !== Meta.SelectionType.SELECTION_CLIPBOARD) return;
        this._onClipboardChanged(source);
      });
    } catch (err) {
      console.warn(`[Clipora] Could not connect selection owner-changed: ${err.message}`);
    }
  }

  _onClipboardChanged(source) {
    if (this._selfWriteSkip) {
      this._selfWriteSkip = false;
      return;
    }

    const mimetypes = source && source.get_mimetypes ? source.get_mimetypes() : [];
    if (
      mimetypes.includes('x-kde-passwordManagerHint') ||
      mimetypes.includes('application/x-keepassxc-password')
    ) {
      return;
    }

    const captureImages = this._settings ? this._settings.get_boolean('capture-images') : true;
    const hasImage = mimetypes.includes('image/png');
    const hasPlainText = mimetypes.some((m) => m.startsWith('text/plain') || m === 'UTF8_STRING' || m === 'STRING');

    if (captureImages && hasImage && !hasPlainText) {
      St.Clipboard.get_default().get_content(St.ClipboardType.CLIPBOARD, 'image/png', (_clip, bytes) => {
        if (!bytes) return;
        const size = bytes.get_size ? bytes.get_size() : 0;
        if (size <= 0) return;
        this._addImageEntry(bytes);
      });
      return;
    }

    St.Clipboard.get_default().get_text(St.ClipboardType.CLIPBOARD, (_clip, text) => {
      if (!text || text.trim() === '') return;
      this._addTextEntry(text);
    });
  }

  _getHistoryLimit() {
    try {
      if (GLib.file_test(this._appSettingsPath, GLib.FileTest.EXISTS)) {
        const [ok, bytes] = GLib.file_get_contents(this._appSettingsPath);
        if (ok) {
          const parsed = SettingsStore.parseSettings(new TextDecoder().decode(bytes));
          return parsed.clipboard.historyLimit;
        }
      }
    } catch (_e) {}
    return this._settings ? this._settings.get_int('history-limit') : 500;
  }

  _addTextEntry(text) {
    this._loadHistory();
    this.history = ClipboardHistory.addEntry(this.history, text, this._getHistoryLimit());
    this._saveHistory();
  }

  _addImageEntry(bytes) {
    try {
      GLib.mkdir_with_parents(this._imagesDir, 0o700);
      const hash = GLib.compute_checksum_for_bytes(GLib.ChecksumType.SHA256, bytes);
      const imgPath = GLib.build_filenamev([this._imagesDir, `${hash}.png`]);
      if (!GLib.file_test(imgPath, GLib.FileTest.EXISTS)) {
        const data = bytes.get_data();
        if (!data || data.length === 0) return;
        GLib.file_set_contents(imgPath, data);
      }
      this._loadHistory();
      this.history = ClipboardHistory.addEntry(
        this.history,
        {
          type: 'image',
          path: imgPath,
          mime: 'image/png',
          bytes: bytes.get_size(),
          hash,
          capturedAt: new Date().toISOString(),
        },
        this._getHistoryLimit()
      );
      this._saveHistory();
    } catch (err) {
      console.warn(`[Clipora] Error saving image entry: ${err.message}`);
    }
  }

  _loadHistory() {
    try {
      if (GLib.file_test(this._historyPath, GLib.FileTest.EXISTS)) {
        const [ok, bytes] = GLib.file_get_contents(this._historyPath);
        if (ok) {
          const raw = new TextDecoder().decode(bytes);
          this.history = ClipboardHistory.parseHistory(raw).entries || [];
        }
      }
    } catch (_e) {
      this.history = [];
    }
  }

  _saveHistory() {
    try {
      GLib.mkdir_with_parents(this._stateDir, 0o700);
      const json = ClipboardHistory.serialize(this.history, this._getHistoryLimit());
      GLib.file_set_contents(this._historyPath, new TextEncoder().encode(json));
      if (this._dbusImpl) {
        this._dbusImpl.emit_signal('HistoryChanged', null);
      }
    } catch (err) {
      console.error(`[Clipora] Error saving history: ${err.message}`);
    }
  }
}
