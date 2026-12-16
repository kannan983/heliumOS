// Mini orb = launcher. Core color = agent status (green up to 50%, orange above, grey = no data),
// thin ring like the big orb. Click: launcher. Right click: agents panel (Noctalia helium/agents).
import QtQuick
import ".."

Pill {
    id: pill
    implicitWidth: implicitHeight + Math.round(8 * s)
    readonly property color core: Agents.peak < 0 ? Theme.dim : Agents.peak > 0.5 ? Theme.warn : Theme.good

    Item {
        width: Math.round(22 * pill.s)
        height: width
        Rectangle {   // ring
            anchors.fill: parent
            radius: width / 2
            color: "transparent"
            border.width: Math.max(1, Math.round(1.5 * pill.s))
            border.color: Qt.rgba(pill.core.r, pill.core.g, pill.core.b, 0.55)
        }
        Rectangle {   // core
            anchors.centerIn: parent
            width: parent.width * 0.5
            height: width
            radius: width / 2
            color: pill.core
            opacity: pill.hovered ? 1 : 0.85
        }
    }

    onClicked: Cmd.noctalia("panel-toggle", "launcher")
    onRightClicked: Cmd.noctalia("panel-toggle", "helium/agents:panel")
}
