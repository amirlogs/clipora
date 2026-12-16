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

const TABS = [
  { id: 'all', label: 'All', mode: 'all', typeFilter: 'all' },
  { id: 'pinned', label: 'Pinned', mode: 'pinned', typeFilter: 'all' },
  { id: 'text', label: 'Text', mode: 'all', typeFilter: 'text' },
  { id: 'image', label: 'Images', mode: 'all', typeFilter: 'image' },
];

const CliporaIndicator = GObject.registerClass(
class CliporaIndicator extends PanelMenu.Button {
  _init(extension) {
    super._init(0.5, 'Clipora');
    this._extension = extension;
    this._activeTab = 'all';
    this._rowWidgets = [];
    this._idleFocusId = 0;

    const icon = new St.Icon({
      icon_name: 'edit-paste-symbolic',
      style_class: 'system-status-icon',
    });
    this.add_child(icon);

    this._buildMenu();
  }

  _buildMenu() {
    this.menu.box.style_class = 'clipora-popup-menu';
    this.menu.box.style = 'min-width: 440px; max-width: 560px;';

    // 1. Search & Clear Row
    const topSection = new PopupMenu.PopupMenuSection();
    const topBox = new St.BoxLayout({
      vertical: false,
      style: 'margin: 6px 10px 4px 10px; spacing: 6px;',
    });

    this.searchEntry = new St.Entry({
      name: 'CliporaSearchEntry',
      hint_text: _('Search clipboard history...'),
      track_hover: true,
      can_focus: true,
      x_expand: true,
      style: 'padding: 6px 10px; border-radius: 6px;',
    });
    this.searchEntry.clutter_text.connect('text-changed', () => {
      this._updateDisplayList(this.searchEntry.get_text());
    });
    this.searchEntry.clutter_text.connect('key-press-event', (_actor, event) => {
      const symbol = event.get_key_symbol();
      if (symbol === Clutter.KEY_Escape) {
        this.menu.close();
        return Clutter.EVENT_STOP;
      }
      if (symbol === Clutter.KEY_Down || symbol === Clutter.KEY_KP_Down) {
        if (this._rowWidgets.length > 0) {
          this._focusRow(0);
          return Clutter.EVENT_STOP;
        }
      }
      if (symbol === Clutter.KEY_Return || symbol === Clutter.KEY_KP_Enter) {
        if (this._currentRows && this._currentRows.length > 0) {
          this._activateRow(this._currentRows[0]);
          return Clutter.EVENT_STOP;
        }
      }
      return Clutter.EVENT_PROPAGATE;
    });
    topBox.add_child(this.searchEntry);

    this._clearButton = new St.Button({
      style_class: 'button',
      can_focus: true,
      track_hover: true,
      style: 'padding: 6px 8px; border-radius: 6px;',
      accessible_name: _('Clear unpinned history'),
    });
    this._clearButton.set_child(new St.Icon({
      icon_name: 'edit-clear-all-symbolic',
      icon_size: 16,
    }));
    this._clearButton.connect('clicked', () => {
      this._extension.clearUnpinned();
      this._updateDisplayList(this.searchEntry.get_text());
    });
    topBox.add_child(this._clearButton);

    const prefsButton = new St.Button({
      style_class: 'button',
      can_focus: true,
      track_hover: true,
      style: 'padding: 6px 8px; border-radius: 6px;',
      accessible_name: _('Clipora Settings'),
    });
    prefsButton.set_child(new St.Icon({
      icon_name: 'emblem-system-symbolic',
      icon_size: 16,
    }));
    prefsButton.connect('clicked', () => {
      this.menu.close();
      this._extension.openPreferences();
    });
    topBox.add_child(prefsButton);

    topSection.actor.add_child(topBox);
    this.menu.addMenuItem(topSection);

    // 2. Filter Tabs Row
    const tabsSection = new PopupMenu.PopupMenuSection();
    this._tabsBox = new St.BoxLayout({
      vertical: false,
      style: 'margin: 2px 10px 6px 10px; spacing: 4px;',
    });
    this._tabButtons = {};
    for (const tab of TABS) {
      const btn = new St.Button({
        label: _(tab.label),
        can_focus: true,
        track_hover: true,
        x_expand: true,
        style: 'padding: 4px 8px; border-radius: 6px; font-size: 0.9em;',
      });
      btn.connect('clicked', () => {
        this._activeTab = tab.id;
        this._syncTabStyles();
        this._updateDisplayList(this.searchEntry.get_text());
      });
      this._tabButtons[tab.id] = btn;
      this._tabsBox.add_child(btn);
    }
    this._syncTabStyles();
    tabsSection.actor.add_child(this._tabsBox);
    this.menu.addMenuItem(tabsSection);

    // 3. Separator
    this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

    // 4. Scrollable Entries List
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

    // Menu open/close lifecycle
    this.menu.connect('open-state-changed', (_menu, isOpen) => {
      if (this._idleFocusId) {
        GLib.source_remove(this._idleFocusId);
        this._idleFocusId = 0;
      }
      if (isOpen) {
        this.searchEntry.set_text('');
        this._updateDisplayList('');
        this._idleFocusId = GLib.idle_add(GLib.PRIORITY_DEFAULT_IDLE, () => {
          this._idleFocusId = 0;
          if (this.searchEntry) {
            this.searchEntry.grab_key_focus();
          }
          return GLib.SOURCE_REMOVE;
        });
      }
    });
  }

  _syncTabStyles() {
    for (const tab of TABS) {
      const btn = this._tabButtons[tab.id];
      if (!btn) continue;
      if (tab.id === this._activeTab) {
        btn.style = 'padding: 4px 8px; border-radius: 6px; font-size: 0.9em; font-weight: bold; background-color: rgba(255, 255, 255, 0.16);';
      } else {
        btn.style = 'padding: 4px 8px; border-radius: 6px; font-size: 0.9em; opacity: 0.75;';
      }
    }
  }

  _focusRow(index) {
    if (index < 0 || index >= this._rowWidgets.length) return;
    const widget = this._rowWidgets[index];
    widget.grab_key_focus();
    this._ensureVisible(widget);
  }

  _ensureVisible(actor) {
    const vadj = this.scrollView.get_vadjustment ? this.scrollView.get_vadjustment() : this.scrollView.vscroll?.adjustment;
    if (!vadj) return;
    const [, y] = actor.get_position();
    const height = actor.get_height();
    const current = vadj.get_value();
    const pageSize = vadj.get_page_size();
    if (y < current) {
      vadj.set_value(y);
    } else if (y + height > current + pageSize) {
      vadj.set_value(y + height - pageSize);
    }
  }

  _activateRow(row) {
    if (!row) return;
    const closeOnCopy = this._extension.shouldCloseOnCopy();
    const shouldAutoPaste = this._extension.shouldAutoPaste();
    if (closeOnCopy || shouldAutoPaste) {
      this.menu.close();
    }
    this._extension.copyRow(row);
  }

  _updateDisplayList(query) {
    this.entriesBox.destroy_all_children();
    this._rowWidgets = [];

    const tab = TABS.find((t) => t.id === this._activeTab) || TABS[0];
    const maxItems = this._extension.getMaxDisplayItems();
    const rows = ClipboardHistory.displayRows(
      this._extension.history,
      query,
      maxItems,
      null,
      null,
      null,
      tab.mode,
      tab.typeFilter
    );
    this._currentRows = rows;

    if (rows.length === 0) {
      const emptyLabel = new St.Label({
        text: query ? _('No matches found') : _('Clipboard history is empty'),
        style: 'padding: 24px; text-align: center; opacity: 0.6;',
      });
      this.entriesBox.add_child(emptyLabel);
      return;
    }

    rows.forEach((row, index) => {
      const itemButton = new St.Button({
        reactive: true,
        can_focus: true,
        track_hover: true,
        style_class: 'popup-menu-item',
        style: 'padding: 7px 10px; margin: 2px 4px; border-radius: 6px;',
        x_expand: true,
      });

      const contentBox = new St.BoxLayout({
        vertical: false,
        x_expand: true,
        y_align: Clutter.ActorAlign.CENTER,
        style: 'spacing: 8px;',
      });

      // Pin button
      const pinBtn = new St.Button({
        reactive: true,
        can_focus: false,
        track_hover: true,
        style: row.pinned ? 'padding: 2px 4px; opacity: 1.0;' : 'padding: 2px 4px; opacity: 0.35;',
        accessible_name: row.pinned ? _('Unpin entry') : _('Pin entry'),
      });
      pinBtn.set_child(new St.Icon({
        icon_name: 'view-pin-symbolic',
        icon_size: 14,
      }));
      pinBtn.connect('clicked', () => {
        this._extension.togglePinRow(row);
        this._updateDisplayList(this.searchEntry.get_text());
      });
      contentBox.add_child(pinBtn);

      // Image thumbnail if available
      if (row.previewImage && GLib.file_test(row.previewImage, GLib.FileTest.EXISTS)) {
        const imgFile = Gio.File.new_for_path(row.previewImage);
        const thumb = new St.Icon({
          gicon: new Gio.FileIcon({ file: imgFile }),
          icon_size: 36,
          style: 'border-radius: 4px;',
        });
        contentBox.add_child(thumb);
      }

      // Entry label
      const rawPreview = row.previewText || row.fullText || '';
      const snippet = rawPreview.replace(/\r?\n/g, ' ').trim().substring(0, 80);
      const textLabel = new St.Label({
        text: snippet || (row.entryType === 'image' ? _('[Image]') : _('(empty)')),
        x_expand: true,
        y_align: Clutter.ActorAlign.CENTER,
      });
      textLabel.clutter_text.ellipsize = 3; // Pango.EllipsizeMode.END
      contentBox.add_child(textLabel);

      // Delete button
      const delBtn = new St.Button({
        reactive: true,
        can_focus: false,
        track_hover: true,
        style: 'padding: 2px 4px; opacity: 0.5;',
        accessible_name: _('Delete entry'),
      });
      delBtn.set_child(new St.Icon({
        icon_name: 'edit-delete-symbolic',
        icon_size: 14,
      }));
      delBtn.connect('clicked', () => {
        this._extension.deleteRow(row);
        this._updateDisplayList(this.searchEntry.get_text());
      });
      contentBox.add_child(delBtn);

      itemButton.set_child(contentBox);

      itemButton.connect('clicked', () => {
        this._activateRow(row);
      });

      itemButton.connect('key-press-event', (_actor, event) => {
        const sym = event.get_key_symbol();
        if (sym === Clutter.KEY_Return || sym === Clutter.KEY_KP_Enter || sym === Clutter.KEY_space) {
          this._activateRow(row);
          return Clutter.EVENT_STOP;
        }
        if (sym === Clutter.KEY_Escape) {
          this.menu.close();
          return Clutter.EVENT_STOP;
        }
        if (sym === Clutter.KEY_Down || sym === Clutter.KEY_KP_Down) {
          if (index + 1 < this._rowWidgets.length) {
            this._focusRow(index + 1);
          }
          return Clutter.EVENT_STOP;
        }
        if (sym === Clutter.KEY_Up || sym === Clutter.KEY_KP_Up) {
          if (index > 0) {
            this._focusRow(index - 1);
          } else {
            this.searchEntry.grab_key_focus();
          }
          return Clutter.EVENT_STOP;
        }
        if (sym === Clutter.KEY_Delete || sym === Clutter.KEY_BackSpace) {
          this._extension.deleteRow(row);
          this._updateDisplayList(this.searchEntry.get_text());
          const nextIdx = Math.min(index, this._rowWidgets.length - 1);
          if (nextIdx >= 0) {
            this._focusRow(nextIdx);
          } else {
            this.searchEntry.grab_key_focus();
          }
          return Clutter.EVENT_STOP;
        }
        if (sym === Clutter.KEY_p || sym === Clutter.KEY_P) {
          this._extension.togglePinRow(row);
          this._updateDisplayList(this.searchEntry.get_text());
          const nextIdx = Math.min(index, this._rowWidgets.length - 1);
          if (nextIdx >= 0) this._focusRow(nextIdx);
          return Clutter.EVENT_STOP;
        }
        return Clutter.EVENT_PROPAGATE;
      });

      this._rowWidgets.push(itemButton);
      this.entriesBox.add_child(itemButton);
    });
  }

  destroy() {
    if (this._idleFocusId) {
      GLib.source_remove(this._idleFocusId);
      this._idleFocusId = 0;
    }
    super.destroy();
  }
});

export default class CliporaExtension extends Extension {
  enable() {
    console.log('[Clipora] Enabling GNOME Shell extension frontend');

    this._settings = this.getSettings();
    this.history = [];
    this._stateDir = GLib.build_filenamev([GLib.get_user_state_dir(), 'clipora']);
    this._historyPath = GLib.build_filenamev([this._stateDir, 'clipboard-history.json']);
    this._imagesDir = GLib.build_filenamev([this._stateDir, 'clipboard-images']);
    this._selfWriteSkip = false;
    this._pasteTimeoutId = 0;
    this._settingsSignalIds = [];
    this._virtualKeyboard = null;

    this._loadHistory();

    this._indicator = new CliporaIndicator(this);
    Main.panel.addToStatusArea(this.uuid, this._indicator);

    this._bindShortcut();
    this._bindSelectionWatcher();

    this._settingsSignalIds.push(
      this._settings.connect('changed::toggle-shortcut', () => {
        Main.wm.removeKeybinding('toggle-shortcut');
        this._bindShortcut();
      }),
      this._settings.connect('changed::history-limit', () => {
        const limit = this._getHistoryLimit();
        this.history = ClipboardHistory.applyLimit(this.history, limit);
        this._saveHistory();
        if (this._indicator && this._indicator.menu.isOpen) {
          this._indicator._updateDisplayList(this._indicator.searchEntry.get_text());
        }
      })
    );
  }

  disable() {
    console.log('[Clipora] Disabling GNOME Shell extension frontend');

    if (this._pasteTimeoutId) {
      GLib.source_remove(this._pasteTimeoutId);
      this._pasteTimeoutId = 0;
    }

    if (this._selectionId) {
      const selection = global.display.get_selection();
      selection.disconnect(this._selectionId);
      this._selectionId = null;
    }

    for (const id of this._settingsSignalIds) {
      if (this._settings) this._settings.disconnect(id);
    }
    this._settingsSignalIds = [];

    Main.wm.removeKeybinding('toggle-shortcut');

    if (this._indicator) {
      this._indicator.destroy();
      this._indicator = null;
    }

    this._virtualKeyboard = null;
    this._settings = null;
    this.history = [];
  }

  _getHistoryLimit() {
    return this._settings ? this._settings.get_int('history-limit') : 100;
  }

  getMaxDisplayItems() {
    return this._settings ? this._settings.get_int('max-display-items') : 50;
  }

  shouldCloseOnCopy() {
    return this._settings ? this._settings.get_boolean('close-on-copy') : true;
  }

  shouldAutoPaste() {
    return this._settings ? this._settings.get_boolean('auto-paste') : false;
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
        () => {
          if (this._indicator) {
            this._indicator.menu.toggle();
          }
        }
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
      console.log('[Clipora] Ignored sensitive password manager clipboard copy');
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

  _addTextEntry(text) {
    const limit = this._getHistoryLimit();
    this.history = ClipboardHistory.addEntry(this.history, text, limit);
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
      const limit = this._getHistoryLimit();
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
        limit
      );
      this._saveHistory();
    } catch (err) {
      console.warn(`[Clipora] Error saving image entry: ${err.message}`);
    }
  }

  copyRow(row) {
    if (!row) return;
    this._selfWriteSkip = true;

    if (row.entryType === 'image' && row.path && GLib.file_test(row.path, GLib.FileTest.EXISTS)) {
      try {
        const [ok, bytes] = GLib.file_get_contents(row.path);
        if (ok && bytes) {
          St.Clipboard.get_default().set_content(
            St.ClipboardType.CLIPBOARD,
            row.mime || 'image/png',
            new GLib.Bytes(bytes)
          );
        }
      } catch (err) {
        this._selfWriteSkip = false;
        console.warn(`[Clipora] Failed to copy image: ${err.message}`);
        return;
      }
    } else {
      const text = row.fullText || row.text || '';
      St.Clipboard.get_default().set_text(St.ClipboardType.CLIPBOARD, text);
    }

    if (this.shouldAutoPaste()) {
      this._simulatePaste();
    }
  }

  _simulatePaste() {
    if (this._pasteTimeoutId) {
      GLib.source_remove(this._pasteTimeoutId);
      this._pasteTimeoutId = 0;
    }

    this._pasteTimeoutId = GLib.timeout_add(GLib.PRIORITY_DEFAULT, 90, () => {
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
        console.warn(`[Clipora] Auto-paste simulation failed: ${err.message}`);
      }
      return GLib.SOURCE_REMOVE;
    });
  }

  togglePinRow(row) {
    if (!row || !row.id) return;
    const nextPinned = !row.pinned;
    this.history = ClipboardHistory.setPinned(this.history, row.id, nextPinned);
    this._saveHistory();
  }

  deleteRow(row) {
    if (!row || !row.id) return;
    this.history = ClipboardHistory.removeEntryById(this.history, row.id);
    this._saveHistory();
  }

  clearUnpinned() {
    this.history = ClipboardHistory.clearHistory(this.history, false);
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
      GLib.mkdir_with_parents(this._stateDir, 0o700);
      const limit = this._getHistoryLimit();
      const json = ClipboardHistory.serialize(this.history, limit);
      GLib.file_set_contents(this._historyPath, new TextEncoder().encode(json));
    } catch (err) {
      console.error(`[Clipora] Error saving history: ${err.message}`);
    }
  }
}
