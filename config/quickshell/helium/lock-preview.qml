// Preview the lock screen without locking: qs -p lock-preview.qml   (helium-lock --preview)
// Same LockView as the real lock, in a normal fullscreen layer on the focused screen; Esc or a
// click closes it.
import QtQuick
import Quickshell
import Quickshell.Wayland

ShellRoot {
    settings.watchFiles: false
    Component.onCompleted: { Agents.live = false; Agents.chime = false }
    QtObject {
        id: fake
        property string password: ""
        property bool busy: false
        property string message: ""
        property bool blank: false
        function poke() {}
        function submit() { message = "Preview: nothing is checked"; password = "" }
    }
    PanelWindow {
        screen: Quickshell.screens.find(s => s.name !== "eDP-1") ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "helium-lock-preview"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
        color: "black"
        LockView {
            anchors.fill: parent
            lockRoot: fake
            screen: parent.screen
            Keys.onEscapePressed: Qt.quit()
        }
    }
}
