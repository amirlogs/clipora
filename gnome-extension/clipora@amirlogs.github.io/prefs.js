import { ExtensionPreferences, gettext as _ } from 'resource:///org/gnome/Shell/Extensions/js/extensions/prefs.js';
import Adw from 'gi://Adw';
import Gio from 'gi://Gio';
import Gtk from 'gi://Gtk';

export default class CliporaPreferences extends ExtensionPreferences {
  fillPreferencesWindow(window) {
    const settings = this.getSettings();

    const page = new Adw.PreferencesPage({
      title: _('General'),
      icon_name: 'edit-paste-symbolic',
    });
    window.add(page);

    const group = new Adw.PreferencesGroup({
      title: _('Behavior'),
      description: _('Configure Clipora clipboard behavior'),
    });
    page.add(group);

    // History limit row
    const limitAdjustment = new Gtk.Adjustment({
      lower: 10,
      upper: 1000,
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
    group.add(limitRow);

    // Close on copy switch
    const closeRow = new Adw.SwitchRow({
      title: _('Close on Selection'),
      subtitle: _('Dismiss popup immediately after selecting or copying an entry'),
    });
    settings.bind('close-on-copy', closeRow, 'active', Gio.SettingsBindFlags.DEFAULT);
    group.add(closeRow);

    // Auto-paste switch (experimental)
    const pasteRow = new Adw.SwitchRow({
      title: _('Auto-Paste (Experimental)'),
      subtitle: _('Attempt to simulate Ctrl+V into the active window upon selection'),
    });
    settings.bind('auto-paste', pasteRow, 'active', Gio.SettingsBindFlags.DEFAULT);
    group.add(pasteRow);
  }
}
