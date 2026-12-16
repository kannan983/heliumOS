// Notifications: bell (bell-off with do-not-disturb), theme-colored dot while there are unread
// notifications, and a short ring when one arrives. Click: recent list. Right click: DND.
import QtQuick
import ".."

Pill {
    id: pill
    ipcName: "notifications"
    dropdown: popup
    Item {
        width: Math.round(20 * pill.s); height: width
        Glyph {
            id: bell
            anchors.centerIn: parent
            name: Notifs.dnd ? "bell-off" : "bell"
            size: 18 * pill.s
            color: Notifs.dnd ? Theme.dim : Theme.text
            transformOrigin: Item.Top
        }
        Rectangle {
            visible: Notifs.unread > 0 && !Notifs.dnd
            width: Math.round(7 * pill.s); height: width; radius: width / 2
            anchors.right: parent.right; anchors.top: parent.top
            color: Theme.accent
            border.width: 1; border.color: Theme.bg
        }
    }
    SequentialAnimation {
        id: ring
        NumberAnimation { target: bell; property: "rotation"; to: 16; duration: 90 }
        NumberAnimation { target: bell; property: "rotation"; to: -14; duration: 120 }
        NumberAnimation { target: bell; property: "rotation"; to: 9; duration: 110 }
        NumberAnimation { target: bell; property: "rotation"; to: -5; duration: 100 }
        NumberAnimation { target: bell; property: "rotation"; to: 0; duration: 90 }
    }
    Connections { target: Notifs; function onArrived() { if (!Notifs.dnd) ring.restart() } }
    onClicked: popup.visible = !popup.visible
    onRightClicked: Notifs.toggleDnd()
    NotificationsPopup { id: popup; anchorItem: pill; s: pill.s }
}
