// Key names as printed on a Logitech MX Keys: "super" is the opt / start (Meta) key.
// Read-only shortcut cheat sheet for the desktop: plain text, no background, nothing to edit.
import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore

PlasmoidItem {
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    readonly property var shortcuts: [
        ["super + Space", "Spotlight"],
        ["super + Tab", "Switch apps"],
        ["super + Q", "Close window"],
        ["Ctrl + ↑",  "Mission Control"],
        ["Ctrl + ↓",  "App windows"],
        ["shift + super + 4", "Screenshot area"],
        // window zones (KZones)
        ["super + ← → ↑ ↓", "Move window to zone"],
        ["shift + super + Space", "Snap window"],
        ["ctrl + super + Space", "Snap all windows"],
        ["super + Backspace", "Unsnap window"],
        ["ctrl + alt + D", "Switch layout"]
    ]

    fullRepresentation: ColumnLayout {
        spacing: 8
        Text {
            text: "super = the opt / start key"
            color: "#aeaeb2"
            font { family: "Inter"; pointSize: 11; weight: Font.DemiBold }
        }
        GridLayout {
            columns: 2
            columnSpacing: 18
            rowSpacing: 8
            Repeater {
                model: shortcuts.length * 2
                Text {
                    readonly property bool isKey: index % 2 === 0
                    text: shortcuts[Math.floor(index / 2)][isKey ? 0 : 1]
                    color: isKey ? "#64d2ff" : "#f5f5f7"
                    font { family: "Inter"; pointSize: 11 }
                }
            }
        }
        Item { Layout.fillHeight: true }   // keep everything packed at the top
    }
}
