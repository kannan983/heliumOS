pragma Singleton
// Keep awake on/off, as written by helium-awake (Noctalia's caffeine can't report its state).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    readonly property bool on: file.text().trim() === "1"
    function toggle() { Quickshell.execDetached(["helium-awake", "toggle"]) }
    function off() { Quickshell.execDetached(["helium-awake", "off"]) }
    FileView {
        id: file
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/helium/awake"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
    }
}
