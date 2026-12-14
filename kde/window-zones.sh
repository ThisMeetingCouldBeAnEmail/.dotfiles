#!/usr/bin/env bash
# Zone snapping for the ultrawide (and the next screen): KZones, a KWin script that works like FancyZones.
# - drag a window: zones show up, drop it on one and it snaps; drag it out again and it gets its old size back
# - apps listed in kzones-layouts.json open straight in their zone, everything else opens floating on top
# - each screen keeps its own layout (Meta+Num1..5 or Ctrl+Alt+D to switch)
# Safe to re-run. Edit kzones-layouts.json and run this again to change the layouts.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
w() { kwriteconfig6 --file kwinrc --group Script-kzones --key "$1" "$2"; }
s() { kwriteconfig6 --file kglobalshortcutsrc --group kwin --key "$1" "$2"; }

echo ":: install KZones"
src="$(mktemp -d)"; trap 'rm -rf "$src"' EXIT
git clone -q --depth 1 https://github.com/gerritdevriese/kzones "$src/kzones"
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
w autoSnapAllNew false               # only the apps in the layout file get placed; the rest float on top
w filterMode 1                       # exclude...
w filterList "$(printf '%s\n' steam xwaylandvideobridge org.kde.spectacle flameshot org.keepassxc.KeePassXC org.kde.krunner org.kde.yakuake)"
w showOsdMessages true
# KWin's own snapping would fight KZones at the edges
kwriteconfig6 --file kwinrc --group Windows --key ElectricBorderMaximize false
kwriteconfig6 --file kwinrc --group Windows --key ElectricBorderTiling false

echo ":: shortcuts: Meta+arrows move between zones (and to the next screen), Meta+Space stays Spotlight"
s "Window Quick Tile Left"   "none,Meta+Left,Quick Tile Window to the Left"
s "Window Quick Tile Right"  "none,Meta+Right,Quick Tile Window to the Right"
s "Window Quick Tile Top"    "none,Meta+Up,Quick Tile Window to the Top"
s "Window Quick Tile Bottom" "none,Meta+Down,Quick Tile Window to the Bottom"
s "KZones: Snap all windows"   "Meta+Ctrl+Space,Meta+Space,KZones: Snap all windows"
s "KZones: Snap active window" "Meta+Shift+Space,Meta+Shift+Space,KZones: Snap active window"

echo ":: enable"
kwriteconfig6 --file kwinrc --group Plugins --key kzonesEnabled true
kwriteconfig6 --file kwinrc --group Plugins --key krohnkiteEnabled false   # auto-tiling would fight the zones
qdbus6 org.kde.KWin /KWin reconfigure
echo "Done. Shortcuts take over fully after the next login."
