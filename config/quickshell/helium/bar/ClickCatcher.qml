// While a bar drop-down is open: an invisible layer over this screen (below the bar, which keeps
// its own clicks) that closes the drop-down on any click. The click itself is used up.
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    visible: Popups.current !== null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal      // stays out of the bar's area
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "helium-clickcatcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onPressed: Popups.close()
    }
}
