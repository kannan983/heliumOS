// This monitor's workspaces of the current mode (Mode.qml: office 1-10, devops 11-20, hacking
// 21-30, all shown as 1-10; 1-5 external monitor, 6-10 laptop), always shown. Occupied ones are bright,
// empty ones dim; the active one sits in an orange pill that slides over when you switch.
// Click: go there. Scroll: next / previous.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Pill {
    id: pill
    interactive: false
    implicitWidth: list.width + Math.round(12 * s)

    readonly property var spaces: Hyprland.workspaces.values
        .filter(w => w.id > Mode.base && w.id <= Mode.base + 10 && w.monitor && screen && w.monitor.name === screen.name)
        .sort((a, b) => a.id - b.id)
    readonly property int activeIndex: spaces.findIndex(w => w.active)
    readonly property real cell: Math.round(26 * s)
    property var hoverWs: null
    Timer { id: hoverTimer; interval: 500; onTriggered: { preview.workspace = pill.hoverWs; preview.visible = true } }
    WorkspacePreview { id: preview; anchorItem: pill; s: pill.s }
    // qs -c helium ipc call bar toggle preview:<id>   (opens the preview without hovering)
    Connections {
        target: BarIpc
        function onToggled(name) {
            if (!name.startsWith("preview:")) return
            const ws = pill.spaces.find(w => String(w.id) === name.slice(8))
            if (!ws) return
            preview.workspace = ws
            preview.visible = !preview.visible
        }
    }

    Item {
        width: list.width
        height: pill.cell

        // the sliding active pill (springs between workspaces)
        Rectangle {
            visible: pill.activeIndex >= 0
            x: pill.activeIndex * (pill.cell + list.spacing)
            width: pill.cell
            height: pill.cell
            radius: height / 2
            color: Theme.alpha(Theme.accent, 0.9)
            Behavior on x { SpringAnimation { spring: 4; damping: 0.35 } }
        }

        Row {
            id: list
            spacing: Math.round(4 * pill.s)
            Repeater {
                model: pill.spaces
                delegate: Item {
                    required property var modelData
                    readonly property bool occupied: modelData.toplevels.values.length > 0
                    width: pill.cell
                    height: pill.cell
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData.id - Mode.base
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(14 * pill.s)
                        font.bold: parent.modelData.active
                        color: parent.modelData.active ? Theme.accentText : parent.occupied ? Theme.text : Theme.dim
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        // hover half a second: preview this workspace
                        onEntered: { pill.hoverWs = parent.modelData; hoverTimer.restart() }
                        onExited: { hoverTimer.stop(); preview.visible = false }
                        onClicked: { preview.visible = false; parent.modelData.activate() }
                        onWheel: w => Quickshell.execDetached(["hyprctl", "eval", "helium.ws_step(" + (w.angleDelta.y > 0 ? -1 : 1) + ")"])
                    }
                }
            }
        }
    }
}
