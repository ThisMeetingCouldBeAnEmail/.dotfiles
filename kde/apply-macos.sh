#!/usr/bin/env bash
# macOS-style KDE Plasma 6 setup (WhiteSur dark). Safe to re-run.
# Needs the WhiteSur KDE, icon, cursor, GTK and Kvantum themes installed:
#   https://github.com/vinceliuice/WhiteSur-kde  (+ -icon-theme, -cursors, -gtk-theme)
set -euo pipefail
w() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }

echo ":: global theme, colors, plasma style, icons, cursor"
w kdeglobals KDE LookAndFeelPackage com.github.vinceliuice.WhiteSur-dark
plasma-apply-colorscheme WhiteSurDark
plasma-apply-desktoptheme WhiteSur-dark
/usr/lib/x86_64-linux-gnu/libexec/plasma-changeicons WhiteSur-dark
plasma-apply-cursortheme WhiteSur-cursors

echo ":: app style (Kvantum) + fonts"
kvantummanager --set WhiteSurDark
w kdeglobals KDE widgetStyle kvantum-dark
w kdeglobals General font        "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
w kdeglobals General menuFont    "Inter,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
w kdeglobals General toolBarFont "Inter,9,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
w kdeglobals General smallestReadableFont "Inter,8,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
w kdeglobals WM activeFont       "Inter,10,-1,5,600,0,0,0,0,0,0,0,0,0,0,1"
w kdeglobals General fixed       "JetBrainsMono Nerd Font,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"

echo ":: window decoration: traffic lights on the left, translucent titlebar"
w kwinrc org.kde.kdecoration2 library org.kde.kwin.aurorae
w kwinrc org.kde.kdecoration2 theme   __aurorae__svg__WhiteSur-dark
w kwinrc org.kde.kdecoration2 ButtonsOnLeft  XIA
w kwinrc org.kde.kdecoration2 ButtonsOnRight ""
w kwinrc org.kde.kdecoration2 BorderSize NoSides
w kwinrc org.kde.kdecoration2 BorderSizeAuto false

echo ":: effects: blur, genie minimize, scale-in windows"
w kwinrc Plugins blurEnabled true
w kwinrc Plugins magiclampEnabled true
w kwinrc Plugins kwin4_effect_scaleEnabled true
w kwinrc Plugins squashEnabled false
w kwinrc Effect-blur BlurStrength 12
w kwinrc Effect-blur NoiseStrength 3

echo ":: Spotlight-style KRunner (centered at the top; Meta+Space like Cmd+Space)"
w krunnerrc General FreeFloating true
# NVIDIA drivers lose KRunner's GPU surface after it hides once, so Meta+Space opens an invisible
# window. Software rendering for this one small window fixes it.
mkdir -p ~/.config/systemd/user/plasma-krunner.service.d
printf '[Service]\nEnvironment=QT_QUICK_BACKEND=software\n' > ~/.config/systemd/user/plasma-krunner.service.d/override.conf
systemctl --user daemon-reload
systemctl --user restart plasma-krunner.service 2>/dev/null || true

echo ":: Cmd+Tab app switcher: one big icon per app, no window previews"
w kwinrc TabBoxAlternative LayoutName big_icons
w kwinrc TabBoxAlternative ApplicationsMode 1
w kwinrc TabBoxAlternative HighlightWindows false
w kwinrc TabBoxAlternative ShowTabBox true

echo ":: macOS shortcuts, Meta = Cmd (active after the next login)"
s() { kwriteconfig6 --file kglobalshortcutsrc --group "$1" --key "$2" "$3"; }
s kwin "Window Close"                            $'Meta+Q\tAlt+F4,Alt+F4,Close Window'
s plasmashell "manage activities"                "none,Meta+Q,Show Activity Switcher"
s kwin "Walk Through Windows Alternative"           "Meta+Tab,,Walk Through Windows Alternative"
s kwin "Walk Through Windows Alternative (Reverse)" "Meta+Shift+Tab,,Walk Through Windows Alternative (Reverse)"
s kwin "Walk Through Windows of Current Application" $'Meta+`\tAlt+`,Alt+`,Walk Through Windows of Current Application'
s kwin "Overview"                                $'Ctrl+Up\tMeta+W,Meta+W,Toggle Overview'     # Mission Control
s kwin "ExposeClassCurrentDesktop"               "Ctrl+Down,none,Toggle Present Windows (Window class on current desktop)"  # App Exposé
kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.krunner.desktop --key _launch $'Meta+Space\tAlt+Space\tSearch'
kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.spectacle.desktop --key FullScreenScreenShot "Meta+Shift+3"
kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.spectacle.desktop --key RectangularRegionScreenShot "Meta+Shift+4"
kwriteconfig6 --file kglobalshortcutsrc --group services --group org.kde.spectacle.desktop --key _launch "Meta+Shift+5"

echo ":: GTK apps"
for v in 3.0 4.0; do
  mkdir -p ~/.config/gtk-$v
  w gtk-$v/settings.ini Settings gtk-theme-name WhiteSur-Dark-solid
  w gtk-$v/settings.ini Settings gtk-icon-theme-name WhiteSur-dark
  w gtk-$v/settings.ini Settings gtk-cursor-theme-name WhiteSur-cursors
  w gtk-$v/settings.ini Settings gtk-font-name "Inter 10"
  w gtk-$v/settings.ini Settings gtk-application-prefer-dark-theme true
  w gtk-$v/settings.ini Settings gtk-decoration-layout "close,minimize,maximize:"
done

echo ":: menu bar (top) + dock (bottom), wallpaper"
WALL="$HOME/.local/share/wallpapers/WhiteSur-dark"
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
// --- menu bar: launcher | app menu ...... tray | clock
panels().forEach(function(p){ if (p.location == 'top') p.remove(); });
var bar = new Panel;
bar.location = 'top'; bar.height = 30; bar.floating = false; bar.hiding = 'none';
var k = bar.addWidget('org.kde.plasma.kickoff');
k.currentConfigGroup = ['General']; k.writeConfig('icon', 'start-here');
bar.addWidget('org.kde.plasma.appmenu');
bar.addWidget('org.kde.plasma.panelspacer');
bar.addWidget('org.kde.plasma.systemtray');
var c = bar.addWidget('org.kde.plasma.digitalclock');
c.currentConfigGroup = ['Appearance'];
c.writeConfig('showDate', true);
c.writeConfig('dateFormat', 'custom');
c.writeConfig('customDateFormat', 'ddd d. MMM');
c.writeConfig('dateDisplayFormat', 'BesideTime');
c.writeConfig('use24hFormat', 2);

// --- dock: floating, centered, hides only when a window touches it
panels().forEach(function(p){
  if (p.location != 'bottom') return;
  p.floating = true; p.hiding = 'dodgewindows'; p.height = 56; p.alignment = 'center'; p.lengthMode = 'fit';
  p.widgets('org.kde.plasma.kickerdash').forEach(function(w){
    w.currentConfigGroup = ['General']; w.writeConfig('useCustomButtonImage', false); w.writeConfig('icon', 'view-app-grid');
  });
});

// --- wallpaper
desktops().forEach(function(d){
  d.wallpaperPlugin = 'org.kde.image';
  d.currentConfigGroup = ['Wallpaper','org.kde.image','General'];
  d.writeConfig('Image', 'file://$WALL/');
});
"
echo ":: menu bar tray like macOS: wifi, bluetooth, sound always; the rest only when active or behind the arrow"
sleep 2   # the new tray needs a moment to create its own containment
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
panels().forEach(function(p){
  if (p.location != 'top') return;
  p.widgets('org.kde.plasma.systemtray').forEach(function(t){
    t.currentConfigGroup = [];
    var tray = desktopById(t.readConfig('SystrayContainmentId'));
    if (!tray) return;
    tray.currentConfigGroup = ['General'];
    tray.writeConfig('shownItems',  ['org.kde.plasma.networkmanagement', 'org.kde.plasma.bluetooth', 'org.kde.plasma.volume']);
    tray.writeConfig('hiddenItems', ['org.kde.plasma.vault', 'org.kde.kscreen', 'org.kde.kdeconnect', 'org.kde.plasma.clipboard',
      'org.kde.plasma.manage-inputmethod', 'org.kde.plasma.keyboardindicator', 'org.kde.plasma.printmanager',
      'org.kde.plasma.brightness', 'org.kde.plasma.notifications', 'org.kde.kupapplet']);
    try { tray.reloadConfig(); } catch (e) {}
  });
});
"
echo ":: Konsole + Yakuake (the drop-down terminal in the menu bar): same look as kitty"
K=~/.local/share/konsole/DebSur.colorscheme
if [ -f "$K" ]; then
  sed -i 's/^Opacity=.*/Opacity=0.78/; s/^Blur=.*/Blur=true/' "$K"
  kwriteconfig6 --file "$K" --group Background --key Color 28,28,30
  kwriteconfig6 --file "$K" --group BackgroundIntense --key Color 28,28,30
  kwriteconfig6 --file "$K" --group Foreground --key Color 242,242,247
fi
P=~/.local/share/konsole/Rice.profile
if [ -f "$P" ]; then
  kwriteconfig6 --file "$P" --group Appearance --key Font "JetBrainsMono Nerd Font,13,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"
  kwriteconfig6 --file "$P" --group Appearance --key EmojiFont "Noto Color Emoji,13,-1,5,400,0,0,0,0,0,0,0,0,0,0,1"  # emoji in the prompt and in ls
  kwriteconfig6 --file "$P" --group Appearance --key LineSpacing 3
  kwriteconfig6 --file "$P" --group Appearance --key CursorShape 1                # beam
  kwriteconfig6 --file "$P" --group Appearance --key UseCustomCursorColor true
  kwriteconfig6 --file "$P" --group Appearance --key CustomCursorColor 10,132,255
  kwriteconfig6 --file "$P" --group General --key TerminalMargin 16
  kwriteconfig6 --file "$P" --group Scrolling --key ScrollBarPosition 2              # hidden
  kwriteconfig6 --file "$P" --group "Terminal Features" --key BlinkingCursorEnabled true
fi
kwriteconfig6 --file yakuakerc --group Appearance --key Translucency true
kwriteconfig6 --file yakuakerc --group Appearance --key Blur true
kwriteconfig6 --file yakuakerc --group Appearance --key BackgroundColor 28,28,30
kwriteconfig6 --file yakuakerc --group Appearance --key BackgroundColorOpacity 0.78
kwriteconfig6 --file yakuakerc --group Window --key Width 60
kwriteconfig6 --file yakuakerc --group Window --key Height 55
kwriteconfig6 --file yakuakerc --group Window --key Position 50
kwriteconfig6 --file yakuakerc --group Window --key ShowTitleBar false
kwriteconfig6 --file yakuakerc --group Window --key ShowTabBar false          # tabs still work: ctrl+shift+t, shift+left/right
kwriteconfig6 --file yakuakerc --group Appearance --key HideSkinBorders true
kwriteconfig6 --file yakuakerc --group Animation --key Frames 14

echo ":: shortcut cheat sheet on the desktop, bottom left (read-only widget)"
PKG="$(dirname "$0")/plasmoids/org.dotfiles.shortcuts"
rm -rf ~/.cache/plasmashell/qmlcache   # else plasmashell keeps showing the old version of the widget
kpackagetool6 --type Plasma/Applet --upgrade "$PKG" >/dev/null 2>&1 || kpackagetool6 --type Plasma/Applet --install "$PKG" >/dev/null
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
var d = desktops()[0];
d.widgets('org.dotfiles.shortcuts').forEach(function(w){ w.remove(); });
d.widgets('org.kde.plasma.notes').forEach(function(w){   // the older editable note version
  w.currentConfigGroup = ['General'];
  if (w.readConfig('noteId') == 'macos-shortcuts') w.remove();
});
"
sleep 2   # let the old one go first, or the new one gets pushed aside
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.evaluateScript "
var d = desktops()[0];
var sg = screenGeometry(d.screen);
d.addWidget('org.dotfiles.shortcuts', 40, sg.height - 440, 320, 380);
"
rm -f ~/.local/share/plasma_notes/macos-shortcuts
kwriteconfig6 --file kscreenlockerrc --group Greeter --group Wallpaper --group org.kde.image --group General --key Image "file://$WALL/"

echo ":: reload"
qdbus6 org.kde.KWin /KWin reconfigure
echo "Done. Log out and back in once so every app picks up the new style."
