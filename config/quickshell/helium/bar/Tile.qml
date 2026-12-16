// Quick-toggle tile: icon + label (+ sub text); filled with the accent when on.
import QtQuick
import ".."

Rectangle {
    id: tile
    property real s: 1
    property string icon
    property string label
    property string sub: ""
    property bool on: false
    signal clicked()
    signal rightClicked()
    implicitHeight: Math.round(56 * s)
    implicitWidth: Math.round(110 * s)
    radius: Math.round(12 * s)
    color: on ? Theme.alpha(Theme.accent, 0.22) : m.containsMouse ? Theme.capsuleHover : Theme.alpha(Theme.text, 0.06)
    Behavior on color { ColorAnimation { duration: 150 } }
    Column {
        anchors.left: parent.left; anchors.leftMargin: Math.round(12 * tile.s)
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(3 * tile.s)
        Glyph { name: tile.icon; size: 17 * tile.s; color: tile.on ? Theme.accent : Theme.text }
        Text { text: tile.label; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * tile.s); font.bold: tile.on }
        Text { visible: tile.sub !== ""; text: tile.sub; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(10 * tile.s); elide: Text.ElideRight; width: tile.width - Math.round(20 * tile.s) }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => e.button === Qt.RightButton ? tile.rightClicked() : tile.clicked()
    }
}
