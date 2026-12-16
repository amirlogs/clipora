import { ExtensionPreferences, gettext as _ } from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';
import Adw from 'gi://Adw';
import Gdk from 'gi://Gdk';
import Gio from 'gi://Gio';
import Gtk from 'gi://Gtk';

function isValidAccelerator(keyval, state) {
  const mask = state & Gtk.accelerator_get_default_mod_mask();
  if (keyval === 0) return false;
  if (
    keyval === Gdk.KEY_Escape ||
    keyval === Gdk.KEY_BackSpace ||
    keyval === Gdk.KEY_Delete
  ) {
    return false;
  }
  return Gtk.accelerator_valid(keyval, mask);
}

export default class CliporaPreferences extends ExtensionPreferences {
  fillPreferencesWindow(window) {
    const settings = this.getSettings();

    const page = new Adw.PreferencesPage({
      title: _('General'),
      icon_name: 'edit-paste-symbolic',
    });
    window.add(page);

    // 1. Behavior group
    const behaviorGroup = new Adw.PreferencesGroup({
      title: _('Behavior'),
      description: _('Configure Clipora clipboard capture and popup behavior'),
    });
    page.add(behaviorGroup);

    const limitAdjustment = new Gtk.Adjustment({
      lower: 10,
      upper: 2000,
      step_increment: 10,
      page_increment: 50,
      value: settings.get_int('history-limit'),
    });
    const limitRow = new Adw.SpinRow({
      title: _('History Limit'),
      subtitle: _('Maximum unpinned entries to retain in history'),
      adjustment: limitAdjustment,
    });
    settings.bind('history-limit', limitAdjustment, 'value', Gio.SettingsBindFlags.DEFAULT);
    behaviorGroup.add(limitRow);

    const captureImagesRow = new Adw.SwitchRow({
      title: _('Capture Images'),
      subtitle: _('Save copied images (PNG) into clipboard history'),
    });
    settings.bind('capture-images', captureImagesRow, 'active', Gio.SettingsBindFlags.DEFAULT);
    behaviorGroup.add(captureImagesRow);

    const closeRow = new Adw.SwitchRow({
      title: _('Close on Selection'),
      subtitle: _('Dismiss popup immediately after selecting or copying an entry'),
    });
    settings.bind('close-on-copy', closeRow, 'active', Gio.SettingsBindFlags.DEFAULT);
    behaviorGroup.add(closeRow);

    const pasteRow = new Adw.SwitchRow({
      title: _('Auto-Paste (Experimental)'),
      subtitle: _('Simulate Ctrl+V into the active window after selecting an entry'),
    });
    settings.bind('auto-paste', pasteRow, 'active', Gio.SettingsBindFlags.DEFAULT);
    behaviorGroup.add(pasteRow);

    // 2. Keyboard Shortcut group
    const shortcutGroup = new Adw.PreferencesGroup({
      title: _('Keyboard Shortcut'),
      description: _('Global keybinding to toggle the Clipora clipboard popup'),
    });
    page.add(shortcutGroup);

    const shortcutLabel = new Gtk.ShortcutLabel({
      valign: Gtk.Align.CENTER,
      disabled_text: _('Disabled'),
    });
    const updateShortcutLabel = () => {
      const bindings = settings.get_strv('toggle-shortcut');
      shortcutLabel.set_accelerator(bindings.length > 0 ? bindings[0] : '');
    };
    updateShortcutLabel();
    settings.connect('changed::toggle-shortcut', updateShortcutLabel);

    const changeButton = new Gtk.Button({
      label: _('Set Shortcut…'),
      valign: Gtk.Align.CENTER,
    });
    changeButton.connect('clicked', () => {
      this._openShortcutDialog(window, settings);
    });

    const shortcutRow = new Adw.ActionRow({
      title: _('Toggle Popup'),
      subtitle: _('Click "Set Shortcut…" and press your desired key combination'),
    });
    shortcutRow.add_suffix(shortcutLabel);
    shortcutRow.add_suffix(changeButton);
    shortcutRow.set_activatable_widget(changeButton);
    shortcutGroup.add(shortcutRow);

    // Detect GNOME Message Tray conflict (<Super>v on stock GNOME / Kali / Fedora)
    this._addConflictWarningIfNeeded(shortcutGroup, settings);
  }

  _addConflictWarningIfNeeded(group, settings) {
    let shellKeybindings = null;
    try {
      const source = Gio.SettingsSchemaSource.get_default();
      if (source && source.lookup('org.gnome.shell.keybindings', true)) {
        shellKeybindings = new Gio.Settings({ schema_id: 'org.gnome.shell.keybindings' });
      }
    } catch (_e) {
      return;
    }
    if (!shellKeybindings) return;

    const conflictRow = new Adw.ActionRow({
      title: _('GNOME Message Tray Conflict Detected'),
      subtitle: _('Stock GNOME / Kali binds Super+V to the Notification List, which can block Clipora.'),
    });

    const fixTrayBtn = new Gtk.Button({
      label: _('Use Super+M for Notifications'),
      valign: Gtk.Align.CENTER,
    });
    fixTrayBtn.connect('clicked', () => {
      shellKeybindings.set_strv('toggle-message-tray', ['<Super>m']);
      refreshConflict();
    });

    const useAltVBtn = new Gtk.Button({
      label: _('Use Alt+V for Clipora'),
      valign: Gtk.Align.CENTER,
    });
    useAltVBtn.connect('clicked', () => {
      settings.set_strv('toggle-shortcut', ['<Alt>v']);
      refreshConflict();
    });

    conflictRow.add_suffix(fixTrayBtn);
    conflictRow.add_suffix(useAltVBtn);
    group.add(conflictRow);

    const refreshConflict = () => {
      const cliporaKeys = settings.get_strv('toggle-shortcut');
      const trayKeys = shellKeybindings.get_strv('toggle-message-tray');
      const hasConflict = cliporaKeys.some((k) => trayKeys.includes(k));
      conflictRow.set_visible(hasConflict);
    };

    refreshConflict();
    settings.connect('changed::toggle-shortcut', refreshConflict);
    shellKeybindings.connect('changed::toggle-message-tray', refreshConflict);
  }

  _openShortcutDialog(parent, settings) {
    const dialog = new Gtk.Window({
      transient_for: parent,
      modal: true,
      resizable: false,
      default_width: 380,
      default_height: 180,
      title: _('Set Toggle Shortcut'),
    });

    const box = new Gtk.Box({
      orientation: Gtk.Orientation.VERTICAL,
      spacing: 12,
      margin_top: 24,
      margin_bottom: 24,
      margin_start: 24,
      margin_end: 24,
      valign: Gtk.Align.CENTER,
    });

    const label = new Gtk.Label({
      label: _('Press a new key combination (e.g. Super+V or Alt+V).\nPress Esc to cancel, or BackSpace to clear.'),
      justify: Gtk.Justification.CENTER,
      wrap: true,
    });
    box.append(label);
    dialog.set_child(box);

    const controller = new Gtk.EventControllerKey();
    controller.connect('key-pressed', (_ctrl, keyval, keycode, state) => {
      if (keyval === Gdk.KEY_Escape) {
        dialog.close();
        return Gdk.EVENT_STOP;
      }
      if (keyval === Gdk.KEY_BackSpace) {
        settings.set_strv('toggle-shortcut', []);
        dialog.close();
        return Gdk.EVENT_STOP;
      }

      const mask = state & Gtk.accelerator_get_default_mod_mask();
      const accel = Gtk.accelerator_name_with_keycode(null, keyval, keycode, mask);
      if (accel && isValidAccelerator(keyval, state)) {
        settings.set_strv('toggle-shortcut', [accel]);
        dialog.close();
        return Gdk.EVENT_STOP;
      }
      return Gdk.EVENT_PROPAGATE;
    });
    dialog.add_controller(controller);
    dialog.present();
  }
}
