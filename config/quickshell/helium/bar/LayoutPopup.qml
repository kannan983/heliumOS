// Layout drop-down: the four tiling layouts with a line about each.
import QtQuick
import QtQuick.Layouts
import ".."

Popup {
    id: popup
    property var lay
    contentWidth: Math.round(330 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(4 * popup.s)
        Heading { s: popup.s; title: "Layout"; note: popup.lay.ws ? "workspace " + popup.lay.ws.id : "" }
        Repeater {
            model: popup.lay.layouts
            ListRow {
                required property var modelData
                s: popup.s
                icon: modelData.icon
                title: modelData.label
                sub: modelData.about
                selected: popup.lay.current === modelData.id
                onClicked: popup.lay.set(modelData.id)
            }
        }
    }
}
