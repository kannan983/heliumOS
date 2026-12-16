// A dark rounded popup under a bar item. Only one is open at a time (Popups.qml); a click
// anywhere else closes it (ClickCatcher.qml), Escape too (Hyprland focus grab).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

PopupWindow {
    id: popup
    property Item anchorItem
    property real s: 1
    default property alias content: body.data
    property real contentWidth: 360
    property real contentHeight: 400
    property bool keyboard: false   // true: take the keyboard (xdg popup grab) for typing; the compositor
                                    // then also closes it on an outside click
    property bool ipcOpen: false    // opened by `helium-qs bar toggle`: no recent click, a grab would fail
    grabFocus: keyboard && !ipcOpen

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Math.round(10 * s)
    implicitWidth: contentWidth
    implicitHeight: contentHeight
    HyprlandFocusGrab {
        windows: [popup]
        active: popup.visible
        onCleared: popup.visible = false
    }
    color: "transparent"
    onVisibleChanged: {
        if (visible) {
            if (Popups.current && Popups.current !== popup) Popups.current.visible = false
            Popups.current = popup
        } else {
            ipcOpen = false
            if (Popups.current === popup) Popups.current = null
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Math.round(14 * popup.s)
        color: Theme.popupBg
        border.color: Theme.border
        Item {
            id: body
            anchors.fill: parent
            anchors.margins: Math.round(18 * popup.s)
        }
    }
}
