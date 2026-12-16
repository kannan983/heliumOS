// Shim for Omarchy's qs.Ui PanelActionButton: a square icon button with a hover fill and a
// tooltip. iconText is a Tabler icon name here (Omarchy uses Nerd Font glyphs, not installed).
import QtQuick
import qs.Commons
import ".."

Rectangle {
    id: root
    property string iconText: ""
    property string tooltipText: ""
    property color foreground: Color.foreground
    property color hoverColor: foreground
    property string fontFamily: Style.font.family
    property real fontSize: Style.font.icon
    property real size: Math.max(Style.space(22), fontSize + Style.spacing.sm * 2)
    signal clicked()
    readonly property bool _hot: mouse.containsMouse && root.enabled
    implicitWidth: size
    implicitHeight: size
    radius: Style.cornerRadius
    color: _hot ? Style.hoverFillFor(hoverColor) : "transparent"
    Behavior on color { ColorAnimation { duration: 60 } }
    Text {
        anchors.centerIn: parent
        text: Theme.glyph(root.iconText)
        color: root.enabled ? (root._hot ? root.hoverColor : root.foreground) : Qt.darker(root.foreground, 2.0)
        font.family: Theme.iconFamily
        font.pixelSize: root.fontSize
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.clicked()
    }
    PanelToolTip {
        visible: root.tooltipText !== "" && mouse.containsMouse
        text: root.tooltipText
        fontFamily: root.fontFamily
    }
}
