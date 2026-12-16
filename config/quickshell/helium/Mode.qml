pragma Singleton
// Desktop mode (Super+F1/F2/F3), read from ~/.local/state/helium/mode which Hyprland writes on a
// switch (watched). Each mode owns ten workspaces: the bar shows base+1..base+10 as 1-10.
// switched(label) fires on a change (not at startup): ModeFlash plays its sweep.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: mode
    readonly property var modes: [
        { name: "office",  label: "Office",  key: "F1", base: 0,  icon: "briefcase",       color: "#ff9f1c" },
        { name: "devops",  label: "DevOps",  key: "F2", base: 10, icon: "cloud-computing", color: "#7aa2f7" },
        { name: "hacking", label: "Hacking", key: "F3", base: 20, icon: "skull",           color: "#ff3131" }
    ]
    property string name: "office"
    property bool ready: false
    readonly property var current: modes.find(m => m.name === name) ?? modes[0]
    readonly property int base: current.base
    signal switched(string label, color tint)

    function set(n) { Quickshell.execDetached(["hyprctl", "eval", "helium.mode('" + n + "')"]) }

    FileView {
        path: Quickshell.env("HOME") + "/.local/state/helium/mode"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const n = text().trim()
            if (n && n !== mode.name) {
                mode.name = n
                if (mode.ready) mode.switched(mode.current.label, mode.current.color)
            }
            mode.ready = true
        }
        onLoadFailed: mode.ready = true
    }
}
