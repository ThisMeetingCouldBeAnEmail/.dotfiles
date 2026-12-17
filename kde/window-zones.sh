#!/usr/bin/env bash
# Zone snapping for two ultrawides, landscape or portrait: KZones, a KWin script that works like FancyZones.
# - drag a window: zones show up, drop it on one and it snaps; drag it out again and it gets its old size back
# - apps listed in kzones-layouts.json open straight in their zone, everything else opens floating on top
# - each screen keeps its own layout (Meta+Num1..5 or Ctrl+Alt+D to switch) and only offers layouts made for
#   its orientation: "orientation": "portrait" in the layout file, landscape if left out (kzones-screens.patch)
# - the primary screen never snaps by itself (no drag zones, no app placement); the shortcuts still work there,
#   and it starts with the layout marked "primary": true (two halves: Meta+Left / Meta+Right)
# Safe to re-run. Edit kzones-layouts.json and run this again to change the layouts.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
w() { kwriteconfig6 --file kwinrc --group Script-kzones --key "$1" "$2"; }

echo ":: install KZones"
src="$(mktemp -d)"; trap 'rm -rf "$src"' EXIT
git clone -q https://github.com/gerritdevriese/kzones "$src/kzones"
git -C "$src/kzones" checkout -q e261b5ffb7af5d16a42764349783b464c70719af   # the commit the patch is made for
git -C "$src/kzones" apply "$here/kzones-screens.patch"
(cd "$src/kzones" && zip -rq kzones.kwinscript src &&
  { kpackagetool6 --type=KWin/Script -u kzones.kwinscript >/dev/null 2>&1 ||
    kpackagetool6 --type=KWin/Script -i kzones.kwinscript >/dev/null; })

echo ":: layouts + behaviour"
w layoutsJson "$(tr -d '\n' < "$here/kzones-layouts.json")"
w enableZoneSelector true            # drag to the top edge: mini map of every zone
w enableZoneOverlay true
w zoneOverlayShowWhen 0              # zones appear as soon as a window is dragged
w zoneOverlayHighlightTarget 1       # cursor anywhere in a zone picks it (not just its little indicator)
w enableEdgeSnapping true            # dragging to a screen edge snaps to the zone there
w rememberWindowGeometries true      # pull a window out of a zone and it gets its old size back
w trackLayoutPerScreen true          # every monitor has its own layout
w manualPrimaryScreen true           # primary screen: snap by shortcut only (from the patch)
w autoSnapAllNew false               # only the apps in the layout file get placed; the rest float on top
w filterMode 1                       # exclude...
w filterList "$(printf '%s\n' steam xwaylandvideobridge org.kde.spectacle flameshot org.keepassxc.KeePassXC org.kde.krunner org.kde.yakuake)"
w showOsdMessages true
# KWin's own snapping would fight KZones at the edges
kwriteconfig6 --file kwinrc --group Windows --key ElectricBorderMaximize false
kwriteconfig6 --file kwinrc --group Windows --key ElectricBorderTiling false

echo ":: shortcuts: Meta+arrows move between zones, Meta+Shift+arrows to the other screen, Meta+Space stays Spotlight"
# through the running shortcut service: it overwrites edits to kglobalshortcutsrc
set_shortcuts() { python3 - <<'PY'
import dbus
META, CTRL, SHIFT, SPACE = 0x10000000, 0x04000000, 0x02000000, 0x20
LEFT, UP, RIGHT, DOWN = 0x01000012, 0x01000013, 0x01000014, 0x01000015
accel = dbus.Interface(dbus.SessionBus().get_object("org.kde.kglobalaccel", "/kglobalaccel"), "org.kde.KGlobalAccel")
def bind(name, *keys):
    seqs = dbus.Array([dbus.Struct([dbus.Array([k, 0, 0, 0], signature="i")], signature="ai") for k in keys], signature="(ai)")
    accel.setForeignShortcutKeys(["kwin", name, "KWin", name], seqs)
for side in ("Left", "Right", "Top", "Bottom"):
    bind(f"Window Quick Tile {side}")
bind("KZones: Move active window left", META | LEFT)
bind("KZones: Move active window right", META | RIGHT)
bind("KZones: Move active window up", META | UP)
bind("KZones: Move active window down", META | DOWN)
bind("KZones: Snap all windows", META | CTRL | SPACE)
bind("KZones: Snap active window", META | SHIFT | SPACE)
PY
}

echo ":: enable"
kwriteconfig6 --file kwinrc --group Plugins --key kzonesEnabled true
kwriteconfig6 --file kwinrc --group Plugins --key krohnkiteEnabled false   # auto-tiling would fight the zones
qdbus6 org.kde.KWin /KWin reconfigure
# KWin caches a script's code by path until logout, so load the new version from a fresh one
live="$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/kzones.XXXXXX")"
cp -r ~/.local/share/kwin/scripts/kzones/. "$live/"
kwin_scripting() { qdbus6 org.kde.KWin /Scripting "org.kde.kwin.Scripting.$1" "${@:2}" >/dev/null; }
kwin_scripting unloadScript kzones
kwin_scripting loadDeclarativeScript "$live/contents/ui/main.qml" kzones
kwin_scripting start
sleep 2   # KZones registers its shortcuts while loading
set_shortcuts
echo "Done."
