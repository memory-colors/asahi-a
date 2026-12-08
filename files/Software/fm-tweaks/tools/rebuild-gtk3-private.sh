#!/bin/bash
# Rebuild the private libgdk-3 + libgtk-3 for Thunar (scroll speed-up: GDK skip-opaque-clear + tree-view keep-pixel-cache-on-scroll patches).
# Run after EVERY Fedora gtk3 update (the thunar-fm launcher silently falls back to stock GTK while the stamp differs). Needs: dnf builddep gtk3 (done once), meson, ninja.
# NOTE 2026-11-15: written from the manual steps that were run by hand; the script itself has not been run end to end. Check the patch hunks still apply (they print on failure).
set -e
P=$HOME/Software/fm-tweaks/patches; DEST=$HOME/.local/opt/gtk3-fm/lib   # path must NOT contain "thunar" (hooks.so from_thunar() would treat these libs as Thunar)
W=$(mktemp -d); cd "$W"; dnf download --source gtk3; rpm2cpio gtk3-*.src.rpm | cpio -idm 2>/dev/null; tar -xf gtk-3*.tar.xz; cd gtk-3*/
for f in ../*.patch; do patch -p1 < "$f"; done                       # Fedora's own patches
patch -p1 < "$P/gdk-skip-opaque-clear_2026-11-15.patch"
patch -p1 < "$P/gtk3-treeview-keep-pixel-cache-on-scroll_2026-11-15.patch"
meson setup b --prefix="$HOME/.local/opt/gtk3-fm" -Dbroadway_backend=true -Dbuiltin_immodules=wayland,waylandgtk -Dcolord=no -Dcloudproviders=false -Dgtk_doc=false -Dinstalled_tests=false -Dman=false -Dprofiler=false -Dtracker3=false -Dxinerama=yes -Ddemos=false -Dexamples=false -Dtests=false
T=$(ninja -C b -t targets all | grep -oE '^(gdk/libgdk-3|gtk/libgtk-3)\.so\.0\.[0-9.]+(:)' | tr -d ':'); ninja -C b $T 2>&1 | tail -2   # real versioned targets (the micro number changes between gtk3 releases)
mkdir -p "$DEST"; cp b/gdk/libgdk-3.so.0.*[0-9] "$DEST/libgdk-3.so.0"; cp b/gtk/libgtk-3.so.0.*[0-9] "$DEST/libgtk-3.so.0"; strip --strip-unneeded "$DEST"/*.so.0
rpm -q --qf '%{VERSION}-%{RELEASE}\n' gtk3 > "$DEST/built-for-gtk3-version"; echo "done: $(cat "$DEST/built-for-gtk3-version") in $DEST"; rm -rf "$W"
