// Omalist (../Omalist.qml): checklist icon + the current mode's open tasks. Left click: tasks,
// right click: notes. The count follows tasks.json on disk, whoever changed it.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Pill {
    id: pill
    property int openCount: 0
    icon: "checklist"
    label: openCount > 0 ? openCount : ""
    onClicked: Quickshell.execDetached(["helium-qs", "omalist", "toggle", "tasks"])
    onRightClicked: Quickshell.execDetached(["helium-qs", "omalist", "toggle", "notes"])

    FileView {
        path: Quickshell.env("HOME") + "/.local/share/omalist/" + Mode.name + "/tasks.json"
        watchChanges: true
        printErrors: false
        onLoaded: {
            let list = []
            try { list = JSON.parse(text() || "[]") } catch (e) { list = [] }
            pill.openCount = Array.isArray(list) ? list.filter(t => t && t.title && !t.done).length : 0
        }
        onLoadFailed: pill.openCount = 0
        onFileChanged: reload()
    }
}
