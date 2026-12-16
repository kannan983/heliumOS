// Current desktop mode: icon in the mode's colour. Click: pick a mode (same as Super+F1/F2/F3).
import QtQuick
import QtQuick.Layouts
import ".."

Pill {
    id: pill
    ipcName: "mode"
    dropdown: popup
    icon: Mode.current.icon
    iconColor: Mode.current.color
    onClicked: popup.visible = !popup.visible

    Popup {
        id: popup
        anchorItem: pill
        s: pill.s
        contentWidth: Math.round(300 * s)
        contentHeight: col.implicitHeight + Math.round(36 * s)
        ColumnLayout {
            id: col
            width: parent.width
            spacing: Math.round(4 * popup.s)
            Heading { s: popup.s; title: "Mode"; note: Mode.current.label }
            Repeater {
                model: Mode.modes
                ListRow {
                    required property var modelData
                    s: popup.s
                    icon: modelData.icon
                    title: modelData.label
                    sub: "Super+" + modelData.key + " · workspaces " + (modelData.base + 1) + "-" + (modelData.base + 10)
                    selected: Mode.name === modelData.name
                    onClicked: { popup.visible = false; Mode.set(modelData.name) }
                }
            }
        }
    }
}
