PREFIX ?= /usr/local
DESTDIR ?=
BINDIR ?= $(PREFIX)/bin
DATADIR ?= $(PREFIX)/share
APPDIR ?= $(DATADIR)/clipora
DESKTOPDIR ?= $(DATADIR)/applications
AUTOSTARTDIR ?= $(PREFIX)/share/autostart
ICONDIR ?= $(DATADIR)/icons/hicolor

.PHONY: all test install uninstall

all:
	@echo "Clipora is ready to install or test."
	@echo "Run 'make test' to run tests, or 'make install' to install."

test:
	node --test tests/*.test.js

install:
	# Directories
	install -d $(DESTDIR)$(APPDIR)
	install -d $(DESTDIR)$(BINDIR)
	install -d $(DESTDIR)$(DESKTOPDIR)
	install -d $(DESTDIR)$(ICONDIR)

	# App files
	cp -a main.qml Clipboard.qml SettingsWindow.qml OcrOverlay.qml capture.sh $(DESTDIR)$(APPDIR)/
	cp -a ClipboardHistory.js EditorEngine.js Keybindings.js SettingsStore.js ThemeDefinitions.js VimEngine.js $(DESTDIR)$(APPDIR)/
	cp -a manifest.json $(DESTDIR)$(APPDIR)/
	cp -a bin Commons Ui qs gnome-qt assets i18n $(DESTDIR)$(APPDIR)/
	if [ -d gnome-extension/clipora@amirlogs.github.io ]; then \
		install -d $(DESTDIR)$(DATADIR)/gnome-shell/extensions; \
		cp -a gnome-extension/clipora@amirlogs.github.io $(DESTDIR)$(DATADIR)/gnome-shell/extensions/; \
	fi

	# Permissions
	chmod +x $(DESTDIR)$(APPDIR)/bin/clipora* $(DESTDIR)$(APPDIR)/capture.sh

	# Global CLI symlink
	ln -sf $(APPDIR)/bin/clipora $(DESTDIR)$(BINDIR)/clipora

	# Desktop entry
	install -m 644 assets/clipora.desktop $(DESTDIR)$(DESKTOPDIR)/clipora.desktop

	# Icons
	if [ -d assets/icons/hicolor ]; then \
		cp -r assets/icons/hicolor/* $(DESTDIR)$(ICONDIR)/; \
	fi

uninstall:
	rm -rf $(DESTDIR)$(APPDIR)
	rm -f $(DESTDIR)$(BINDIR)/clipora
	rm -f $(DESTDIR)$(DESKTOPDIR)/clipora.desktop
	find $(DESTDIR)$(ICONDIR) -name "clipora.*" -delete 2>/dev/null || true
