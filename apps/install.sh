#!/usr/bin/env bash
# app themes beyond the terminal: vs code + cursor, konsole/yakuake, kate/kwrite, obsidian.
# every app gets the same xcode-style "iOS Dark" colours on the apple system palette.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"

echo ":: vs code + cursor: iOS theme"
for ext in ~/.vscode/extensions ~/.cursor/extensions; do
  [ -d "$(dirname "$ext")" ] || continue
  mkdir -p "$ext" && rm -rf "$ext/debsur.ios-theme-1.0.0" && cp -r "$here/vscode/ios-theme" "$ext/debsur.ios-theme-1.0.0"
done
for s in ~/.config/Code/User/settings.json ~/.config/Cursor/User/settings.json; do
  [ -d "$(dirname "$(dirname "$s")")" ] || continue
  if [ ! -f "$s" ]; then mkdir -p "$(dirname "$s")" && printf '{\n  "workbench.colorTheme": "iOS Dark"\n}\n' > "$s"
  elif ! grep -q '"workbench.colorTheme"' "$s"; then echo "   pick 'iOS Dark' in $(dirname "$s") (Preferences: Color Theme)"; fi
done

echo ":: konsole + yakuake: DebSur colours, Rice profile"
mkdir -p ~/.local/share/konsole && cp "$here"/konsole/* ~/.local/share/konsole/
kwriteconfig6 --file konsolerc --group "Desktop Entry" --key DefaultProfile Rice.profile
kwriteconfig6 --file yakuakerc --group "Desktop Entry" --key DefaultProfile Rice.profile

echo ":: kate + kwrite: iOS Dark editor theme"
mkdir -p ~/.local/share/org.kde.syntax-highlighting/themes
cp "$here/kate/ios-dark.theme" ~/.local/share/org.kde.syntax-highlighting/themes/
for rc in katerc kwriterc; do
  kwriteconfig6 --file "$rc" --group "KTextEditor Renderer" --key "Auto Color Theme Selection" false
  kwriteconfig6 --file "$rc" --group "KTextEditor Renderer" --key "Color Theme" "iOS Dark"
done

bash "$here/obsidian/install.sh"

echo ":: meld + mousepad (gtksourceview): iOS Dark"
for v in 4 5; do mkdir -p ~/.local/share/gtksourceview-$v/styles && cp "$here/gtksourceview/ios.xml" ~/.local/share/gtksourceview-$v/styles/; done
command -v mousepad >/dev/null && gsettings set org.xfce.mousepad.preferences.view color-scheme ios 2>/dev/null || true
command -v meld >/dev/null && { gsettings set org.gnome.meld style-scheme ios; gsettings set org.gnome.meld highlight-syntax true; } 2>/dev/null || true

echo ":: ghidra: macOS Dark"
for g in ~/.config/ghidra/ghidra_*; do
  [ -d "$g" ] || continue
  mkdir -p "$g/themes" && cp "$here/ghidra/macOS_Dark.theme" "$g/themes/"
  p="$g/preferences"; touch "$p"
  sed -i '/^Theme=/d' "$p"; printf 'Theme=File\\:%s/themes/macOS_Dark.theme\n' "$g" >> "$p"   # ghidra escapes the colon
done

echo ":: flatpak apps: read-only access to the gtk themes, icons and cursors"
if command -v flatpak >/dev/null; then
  flatpak override --user --filesystem=~/.themes:ro --filesystem=~/.icons:ro \
    --filesystem=xdg-data/themes:ro --filesystem=xdg-data/icons:ro \
    --filesystem=xdg-config/gtk-3.0:ro --filesystem=xdg-config/gtk-4.0:ro
fi
