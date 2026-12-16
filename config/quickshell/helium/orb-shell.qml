// The audio orb as its own Quickshell process (own main thread and renderer, so the bar
// can't make it drop frames, and it restarts on its own):
//   helium-orb start | stop | restart      helium-qs orb menu | reset
// Shares this folder with the bar (Orb.qml, Jarvis.qml, shaders, Agents/SysStats/Input).
import QtQuick
import Quickshell

ShellRoot {
    settings.watchFiles: false        // no live reload (see shell.qml)
    Component.onCompleted: Agents.chime = false   // live agent state for the Geodesic style, no second chime
    Orb {}
}
