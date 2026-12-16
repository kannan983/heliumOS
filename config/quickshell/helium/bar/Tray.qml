// App tray icons (Teams etc.). Click: open the app. Right click: its menu.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import ".."

Pill {
    id: pill
    property var barWindow
    visible: SystemTray.items.values.length > 0
    interactive: false

    Repeater {
        model: SystemTray.items
        delegate: MouseArea {
            id: item
            required property var modelData
            visible: !/remmina/i.test(String(modelData.id))   // user doesn't want Remmina's icon
            width: Math.round(20 * pill.s)
            height: width
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            // the app's icon; a neutral app glyph when the theme doesn't have it (no magenta square)
            readonly property string iconName: String(item.modelData.icon).replace(/^image:\/\/icon\//, "").split("?")[0]
            readonly property bool themed: String(item.modelData.icon).startsWith("image://icon/")
            readonly property bool found: !themed || Quickshell.hasThemeIcon(iconName)
            IconImage { anchors.fill: parent; visible: item.found; source: item.found ? item.modelData.icon : "" }
            Glyph { anchors.centerIn: parent; visible: !item.found; name: "app-window"; size: 17 * pill.s }
            onClicked: m => {
                if (m.button === Qt.RightButton || item.modelData.onlyMenu) {
                    const p = item.mapToItem(null, 0, item.height)
                    item.modelData.display(pill.barWindow, p.x, p.y + Math.round(8 * pill.s))
                } else if (m.button === Qt.MiddleButton) item.modelData.secondaryActivate()
                else item.modelData.activate()
            }
            onWheel: w => item.modelData.scroll(w.angleDelta.y, false)
        }
    }
}
