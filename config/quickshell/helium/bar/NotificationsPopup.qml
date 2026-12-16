// Recent notifications (seen since Quickshell started; Noctalia keeps the real history),
// do-not-disturb, clear, and a link to Noctalia's full history.
import QtQuick
import QtQuick.Layouts
import ".."

Popup {
    id: popup
    contentWidth: Math.round(400 * s)
    contentHeight: Math.min(Math.round(560 * s), col.implicitHeight + Math.round(36 * s))
    onVisibleChanged: if (visible) { Notifs.markRead(); Notifs.refreshDnd() }
    function ago(t) {
        const m = Math.round((Date.now() - t) / 60000)
        return m < 1 ? "now" : m < 60 ? m + " min" : Math.floor(m / 60) + " h"
    }
    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: Math.round(6 * popup.s)
            Heading { s: popup.s; title: "Notifications"; button: Notifs.dnd ? "bell-off" : "bell"; buttonOn: Notifs.dnd; onButtonClicked: Notifs.toggleDnd() }
            Text {
                text: Notifs.dnd ? "Do not disturb is on" : Notifs.items.length ? "" : "Nothing new"
                visible: text !== ""
                color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
            }
            Repeater {
                model: Notifs.items
                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: body.implicitHeight + Math.round(20 * popup.s)
                    radius: Math.round(10 * popup.s)
                    color: Theme.alpha(Theme.text, 0.05)
                    ColumnLayout {
                        id: body
                        anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        anchors.leftMargin: Math.round(12 * popup.s); anchors.rightMargin: Math.round(12 * popup.s)
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: modelData.app; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(11 * popup.s); Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: popup.ago(modelData.time); color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(11 * popup.s) }
                        }
                        Text { Layout.fillWidth: true; text: modelData.summary; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(13 * popup.s); font.bold: true; elide: Text.ElideRight }
                        Text { Layout.fillWidth: true; visible: text !== ""; text: modelData.body; color: Theme.text; opacity: 0.8; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s); wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: Math.round(4 * popup.s)
                ListRow { s: popup.s; icon: "trash"; title: "Clear"; visible: Notifs.items.length > 0; onClicked: Notifs.clear() }
                ListRow { s: popup.s; icon: "history"; title: "Full history"; onClicked: { popup.visible = false; Cmd.noctalia("panel-toggle", "control-center", "notifications") } }
            }
        }
    }
}
