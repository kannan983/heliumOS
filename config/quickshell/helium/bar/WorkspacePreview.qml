// Hover preview of one workspace: its windows as screenshots, laid out like on screen.
// Captured once when it opens (not live), so it costs nothing while closed.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

PopupWindow {
    id: preview
    property Item anchorItem
    property var workspace: null
    property real s: 1
    readonly property var mon: workspace ? workspace.monitor : null
    readonly property real boxW: Math.round(340 * s)
    readonly property real scale: mon ? boxW / (mon.width / mon.scale) : 1
    readonly property real boxH: mon ? Math.round(mon.height / mon.scale * scale) : Math.round(190 * s)

    anchor.item: anchorItem
    anchor.edges: Edges.Bottom
    anchor.gravity: Edges.Bottom
    anchor.margins.top: Math.round(10 * s)
    implicitWidth: boxW + Math.round(16 * s)
    implicitHeight: boxH + Math.round(16 * s)
    color: "transparent"
    onVisibleChanged: if (visible) Hyprland.refreshToplevels()

    Rectangle {
        anchors.fill: parent
        radius: Math.round(12 * preview.s)
        color: Theme.popupBg
        border.color: Theme.border

        Item {
            id: box
            x: Math.round(8 * preview.s); y: x
            width: preview.boxW
            height: preview.boxH
            clip: true

            Text {
                anchors.centerIn: parent
                visible: !preview.workspace || preview.workspace.toplevels.values.length === 0
                text: "Empty"
                color: Theme.dim
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(13 * preview.s)
            }

            Repeater {
                model: preview.visible && preview.workspace ? preview.workspace.toplevels.values : []
                delegate: Item {
                    id: tile
                    required property var modelData
                    readonly property var ipc: modelData.lastIpcObject || {}
                    readonly property var at: ipc.at || [0, 0]
                    readonly property var size: ipc.size || [0, 0]
                    x: (at[0] - (preview.mon ? preview.mon.x : 0)) * preview.scale
                    y: (at[1] - (preview.mon ? preview.mon.y : 0)) * preview.scale
                    width: size[0] * preview.scale
                    height: size[1] * preview.scale
                    ScreencopyView {
                        anchors.fill: parent
                        captureSource: tile.modelData.wayland
                        live: false
                        constraintSize: Qt.size(tile.width, tile.height)
                    }
                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.alpha(Theme.text, 0.27); radius: 4 }
                }
            }
        }
    }
}
