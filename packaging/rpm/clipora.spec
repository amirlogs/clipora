Name:           clipora
Version:        0.1.0
Release:        1%{?dist}
Summary:        Modern, keyboard-driven Wayland clipboard manager for Linux

License:        MIT
URL:            https://github.com/amirlogs/clipora
Source0:        https://github.com/amirlogs/clipora/releases/download/v%{version}/clipora-%{version}.tar.gz

BuildArch:      noarch
BuildRequires:  make
BuildRequires:  nodejs >= 20

Requires:       quickshell
Requires:       wl-clipboard
Requires:       wtype
Requires:       jq
Requires:       perl-JSON-PP

Recommends:     tesseract
Recommends:     tesseract-langpack-eng
Recommends:     grim
Recommends:     slurp
Recommends:     xdg-utils

%description
Clipora is a fast, keyboard-centric Wayland clipboard manager built for modern
Linux desktops (COSMIC, GNOME, Sway, Hyprland, KDE). Features include two-pane
live editing, built-in Vim modal navigation, silent interactive OCR, instant
search, and cross-desktop theme harmonization.

%prep
%autosetup -c

%build
# No compilation required (interpreted QML, JS, and Shell)

%check
node --test tests/*.test.js

%install
%make_install PREFIX=%{_prefix}

%files
%license LICENSE
%doc README.md
%{_bindir}/clipora
%{_datadir}/clipora/
%{_datadir}/applications/clipora.desktop
%{_datadir}/icons/hicolor/*/apps/clipora.*

%changelog
* Sun Nov 29 2026 Amir Ali <amirlogs@github> - 0.1.0-1
- Initial Clipora release with All/Pinned tabs, two-pane editor, Vim engine, and silent OCR.
