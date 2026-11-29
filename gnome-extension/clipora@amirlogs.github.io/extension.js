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

const CliporaIndicator = GObject.registerClass(
class CliporaIndicator extends PanelMenu.Button {
  _init(extension) {
    super._init(0.5, 'Clipora');
    this._extension = extension;

    // Panel icon
    const icon = new St.Icon({
      icon_name: 'edit-paste-symbolic',
      style_class: 'system-status-icon',
    });
    this.add_child(icon);

    this._buildMenu();
  }

  _buildMenu() {
    this.menu.box.style_class = 'clipora-popup-menu';
    this.menu.box.style = 'min-width: 440px; max-width: 580px;';

    // 1. Search Box
    const searchSection = new PopupMenu.PopupMenuSection();
    this.searchEntry = new St.Entry({
      name: 'CliporaSearchEntry',
      hint_text: _('Search clipboard history...'),
      track_hover: true,
      can_focus: true,
      style: 'margin: 6px 10px; padding: 6px 10px; border-radius: 6px;',
    });
    this.searchEntry.clutter_text.connect('text-changed', () => {
      this._updateDisplayList(this.searchEntry.get_text());
    });
    this.searchEntry.clutter_text.connect('key-press-event', (actor, event) => {
      const symbol = event.get_key_symbol();
      if (symbol === Clutter.KEY_Escape) {
        this.menu.close();
        return Clutter.EVENT_STOP;
      }
      return Clutter.EVENT_PROPAGATE;
    });

    searchSection.actor.add_child(this.searchEntry);
    this.menu.addMenuItem(searchSection);

    // 2. Separator
    this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

    // 3. Scrollable Entries List
    this.scrollSection = new PopupMenu.PopupMenuSection();
    this.scrollView = new St.ScrollView({
      style: 'max-height: 420px; min-height: 120px;',
      hscrollbar_policy: St.PolicyType.NEVER,
      vscrollbar_policy: St.PolicyType.AUTOMATIC,
    });
    this.entriesBox = new St.BoxLayout({
      vertical: true,
      style: 'padding: 4px;',
    });
    this.scrollView.add_child(this.entriesBox);
    this.scrollSection.actor.add_child(this.scrollView);
    this.menu.addMenuItem(this.scrollSection);

    // Menu open event
    this.menu.connect('open-state-changed', (menu, isOpen) => {
      if (isOpen) {
        this.searchEntry.set_text('');
        this._updateDisplayList('');
        GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
          this.searchEntry.grab_key_focus();
          return GLib.SOURCE_REMOVE;
        });
      }
    });
  }

  _updateDisplayList(query) {
    this.entriesBox.destroy_all_children();
    const rows = ClipboardHistory.displayRows(this._extension.history, 'all', 'all', query);

    if (rows.length === 0) {
      const emptyLabel = new St.Label({
        text: query ? _('No matches found') : _('Clipboard history is empty'),
        style: 'padding: 24px; text-align: center; opacity: 0.6;',
      });
      this.entriesBox.add_child(emptyLabel);
      return;
    }

    rows.slice(0, 30).forEach((row) => {
      const itemBox = new St.BoxLayout({
        reactive: true,
        can_focus: true,
        track_hover: true,
        style_class: 'popup-menu-item',
        style: 'padding: 8px 12px; margin: 2px 4px; border-radius: 6px;',
      });

      // Pin indicator
      const pinLabel = new St.Label({
        text: row.pinned ? '📌 ' : '   ',
        style: 'opacity: 0.85;',
      });
      itemBox.add_child(pinLabel);

      // Text snippet
      const previewText = (row.displayClean || row.fullText || '')
        .replace(/\r?\n/g, ' ')
        .substring(0, 75);
      const textLabel = new St.Label({
        text: previewText,
        y_align: Clutter.ActorAlign.CENTER,
      });
      textLabel.clutter_text.ellipsize = 3; // Ellipsize at end
      itemBox.add_child(textLabel);

      // Click to copy and close
      const clickAction = new Clutter.ClickAction();
      clickAction.connect('clicked', () => {
        this._extension.copyRow(row);
        this.menu.close();
      });
      itemBox.add_action(clickAction);

      // Key handling on item
      itemBox.connect('key-press-event', (actor, event) => {
        const sym = event.get_key_symbol();
        if (sym === Clutter.KEY_Return || sym === Clutter.KEY_KP_Enter) {
          this._extension.copyRow(row);
          this.menu.close();
          return Clutter.EVENT_STOP;
        } else if (sym === Clutter.KEY_Delete) {
          this._extension.deleteRow(row);
          this._updateDisplayList(this.searchEntry.get_text());
          return Clutter.EVENT_STOP;
        } else if (sym === Clutter.KEY_p || sym === Clutter.KEY_P) {
          this._extension.togglePinRow(row);
          this._updateDisplayList(this.searchEntry.get_text());
          return Clutter.EVENT_STOP;
        }
        return Clutter.EVENT_PROPAGATE;
      });

      this.entriesBox.add_child(itemBox);
    });
  }
});

export default class CliporaExtension extends Extension {
  enable() {
    console.log('[Clipora] Enabling GNOME Shell extension frontend');

    this._settings = this.getSettings();
    this.history = [];
    this._historyPath = GLib.build_filenamev([GLib.get_user_state_dir(), 'clipora', 'clipboard-history.json']);
    this._loadHistory();

    // 1. Create panel indicator
    this._indicator = new CliporaIndicator(this);
    Main.panel.addToStatusArea(this.uuid, this._indicator);

    // 2. Global shortcut binding
    this._bindShortcut();

    // 3. Selection watcher (owner-changed)
    this._bindSelectionWatcher();
  }

  disable() {
    console.log('[Clipora] Disabling GNOME Shell extension frontend');

    // 1. Disconnect selection watcher
    if (this._selectionId) {
      const selection = global.display.get_selection();
      selection.disconnect(this._selectionId);
      this._selectionId = null;
    }

    // 2. Unbind global shortcut
    Main.wm.removeKeybinding('toggle-shortcut');

    // 3. Destroy indicator widget
    if (this._indicator) {
      this._indicator.destroy();
      this._indicator = null;
    }

    this._settings = null;
    this.history = [];
  }

  _bindShortcut() {
    Main.wm.addKeybinding(
      'toggle-shortcut',
      this._settings,
      Meta.KeyBindingFlags.IGNORE_AUTOREPEAT,
      Shell.ActionMode.NORMAL | Shell.ActionMode.OVERVIEW | Shell.ActionMode.POPUP,
      () => {
        if (this._indicator) {
          this._indicator.menu.toggle();
        }
      }
    );
  }

  _bindSelectionWatcher() {
    try {
      const selection = global.display.get_selection();
      this._selectionId = selection.connect('owner-changed', (sel, type, source) => {
        if (type !== Meta.SelectionType.SELECTION_CLIPBOARD) return;
        this._onClipboardChanged(source);
      });
    } catch (err) {
      console.warn(`[Clipora] Could not connect selection owner-changed: ${err.message}`);
    }
  }

  _onClipboardChanged(source) {
    if (source) {
      const mimetypes = source.get_mimetypes ? source.get_mimetypes() : [];
      // Password manager suppression
      if (mimetypes.includes('x-kde-passwordManagerHint') ||
          mimetypes.includes('application/x-keepassxc-password')) {
        console.log('[Clipora] Ignored sensitive password manager clipboard copy');
        return;
      }
    }

    St.Clipboard.get_default().get_text(St.ClipboardType.CLIPBOARD, (clip, text) => {
      if (!text || text.trim() === '') return;
      this._addTextEntry(text);
    });
  }

  _addTextEntry(text) {
    const limit = this._settings ? this._settings.get_int('history-limit') : 100;
    this.history = ClipboardHistory.addEntry(this.history, text, limit);
    this._saveHistory();
  }

  copyRow(row) {
    if (!row) return;
    const text = row.fullText || row.text || '';
    St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
    console.log(`[Clipora] Copied entry to clipboard: ${text.substring(0, 30)}...`);

    // Attempt auto-paste if enabled
    if (this._settings && this._settings.get_boolean('auto-paste')) {
      this._simulatePaste();
    }
  }

  _simulatePaste() {
    // In GNOME 46, virtual input simulation can be attempted through Clutter / Meta
    try {
      console.log('[Clipora] Auto-paste requested; user may paste with Ctrl+V');
    } catch (e) {
      console.warn(`[Clipora] Auto-paste simulation not permitted: ${e.message}`);
    }
  }

  togglePinRow(row) {
    if (!row || !row.id) return;
    this.history = ClipboardHistory.setPinned(this.history, row.id, !row.pinned);
    this._saveHistory();
  }

  deleteRow(row) {
    if (!row || !row.id) return;
    this.history = ClipboardHistory.removeEntryById(this.history, row.id);
    this._saveHistory();
  }

  _loadHistory() {
    try {
      if (GLib.file_test(this._historyPath, GLib.FileTest.EXISTS)) {
        const [ok, bytes] = GLib.file_get_contents(this._historyPath);
        if (ok) {
          const raw = new TextDecoder().decode(bytes);
          const parsed = ClipboardHistory.parseHistory(raw);
          this.history = parsed.entries || [];
        }
      }
    } catch (err) {
      console.warn(`[Clipora] Error loading history: ${err.message}`);
      this.history = [];
    }
  }

  _saveHistory() {
    try {
      const dir = GLib.path_get_dirname(this._historyPath);
      GLib.mkdir_with_parents(dir, 0o700);
      const limit = this._settings ? this._settings.get_int('history-limit') : 100;
      const json = ClipboardHistory.serialize(this.history, limit);
      GLib.file_set_contents(this._historyPath, new TextEncoder().encode(json));
    } catch (err) {
      console.error(`[Clipora] Error saving history: ${err.message}`);
    }
  }
}
