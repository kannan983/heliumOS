// Drop-down title row: big title, optional right-side text and a small icon button.
import QtQuick
import QtQuick.Layouts
import ".."

RowLayout {
    id: head
    property real s: 1
    property string title
    property string note: ""
    property string button: ""         // icon name; "" = none
    property bool buttonOn: false
    signal buttonClicked()
    Layout.fillWidth: true
    Text { text: head.title; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(19 * head.s); font.bold: true; Layout.fillWidth: true }
    Text { visible: head.note !== ""; text: head.note; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * head.s) }
    Rectangle {
        visible: head.button !== ""
        implicitWidth: Math.round(30 * head.s); implicitHeight: implicitWidth; radius: width / 2
        color: head.buttonOn ? Theme.alpha(Theme.accent, 0.25) : bm.containsMouse ? Theme.capsuleHover : "transparent"
        Glyph { anchors.centerIn: parent; name: head.button; size: 16 * head.s; color: head.buttonOn ? Theme.accent : Theme.text }
        MouseArea { id: bm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: head.buttonClicked() }
    }
}
