pragma Singleton
// Is Ctrl held? Hyprland writes 1/0 to $XDG_RUNTIME_DIR/helium-orb-edit on Ctrl press/release
// (non-consuming binds in hyprland.lua), because a layer surface without keyboard focus
// can't see modifiers itself.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: input
    property bool ctrlHeld: false
    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/helium-orb-edit"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: input.ctrlHeld = text().trim() === "1"
    }
}
