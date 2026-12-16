// A selectable row in a drop-down: icon, title, optional sub line, optional right text / button.
import QtQuick
import QtQuick.Layouts
import ".."

Rectangle {
    id: row
    property real s: 1
    property string icon: ""
    property string title
    property string sub: ""
    property string note: ""
    property bool selected: false
    property bool busy: false
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: Math.round((sub !== "" ? 48 : 38) * s)
    radius: Math.round(8 * s)
    color: selected ? Theme.alpha(Theme.accent, 0.18) : m.containsMouse ? Theme.capsuleHover : "transparent"
    opacity: busy ? 0.6 : 1
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Math.round(10 * row.s); anchors.rightMargin: Math.round(10 * row.s)
        spacing: Math.round(10 * row.s)
        Glyph { visible: row.icon !== ""; name: row.icon; size: 16 * row.s; color: row.selected ? Theme.accent : Theme.text }
        ColumnLayout {
            spacing: 1
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: row.title; elide: Text.ElideRight; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(13 * row.s); font.bold: row.selected }
            Text { visible: row.sub !== ""; Layout.fillWidth: true; text: row.sub; elide: Text.ElideRight; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(11 * row.s) }
        }
        Text { visible: row.note !== ""; text: row.note; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(11 * row.s) }
    }
    MouseArea { id: m; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !row.busy; onClicked: row.clicked() }
}
