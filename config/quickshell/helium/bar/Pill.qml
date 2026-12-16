// One widget capsule: optional icon + label, hover highlight, click / right / middle / scroll.
// Put extra items inside (they go after the label). interactive: false lets children take the mouse.
import QtQuick
import Quickshell.Hyprland
import ".."

Rectangle {
    id: pill
    property real s: 1
    property string icon: ""
    property string label: ""
    property color iconColor: Theme.text
    property color labelColor: Theme.text
    property bool interactive: true
    readonly property bool hovered: mouse.containsMouse
    default property alias extra: extraRow.data
    property alias overlay: overlayItem.data   // drawn behind the content, clipped to the pill

    signal clicked()
    signal rightClicked()
    signal middleClicked()
    signal scrolled(int step)   // +1 up, -1 down

    // drop-down wiring: set `dropdown` and `ipcName`, and `helium-qs bar toggle <ipcName>`
    // opens it on the focused monitor (keys / testing)
    property var dropdown: null
    property string ipcName: ""
    property var screen: null
    Connections {
        target: pill.ipcName !== "" ? BarIpc : null
        function onToggled(name) {
            if (name === pill.ipcName && pill.dropdown && pill.screen && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === pill.screen.name) {
                if (!pill.dropdown.visible && "ipcOpen" in pill.dropdown) pill.dropdown.ipcOpen = true
                pill.dropdown.visible = !pill.dropdown.visible
            }
        }
    }

    implicitHeight: Math.round(30 * s)
    implicitWidth: row.implicitWidth + Math.round(20 * s)
    radius: height / 2
    color: hovered ? Theme.capsuleHover : Theme.capsule
    Behavior on color { ColorAnimation { duration: 120 } }

    Item {
        id: overlayItem
        anchors.fill: parent
        clip: true
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: Math.round(6 * pill.s)
        Glyph {
            visible: pill.icon !== ""
            name: pill.icon
            size: 18 * pill.s
            color: pill.iconColor
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            visible: pill.label !== ""
            text: pill.label
            font.family: Theme.fontFamily
            font.pixelSize: Math.round(15 * pill.s)   // bar text (was 14, user wanted one size up)
            color: pill.labelColor
            anchors.verticalCenter: parent.verticalCenter
        }
        Row {
            id: extraRow
            spacing: Math.round(6 * pill.s)
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: pill.interactive
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: m => {
            if (m.button === Qt.RightButton) pill.rightClicked()
            else if (m.button === Qt.MiddleButton) pill.middleClicked()
            else pill.clicked()
        }
        onWheel: w => pill.scrolled(w.angleDelta.y > 0 ? 1 : -1)
    }
}
