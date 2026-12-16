// The mode switch "HUD" moment (Iron Man's blue -> red): a wash in the mode's colour that
// fades, a scan line sweeping down and the mode name, ~0.9 s. Click-through, and the window only
// exists while it plays.
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: win
    property string text: ""
    property color tint: "white"
    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "helium-modeflash"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Connections {
        target: Mode
        function onSwitched(label, tint) {
            win.text = label.toUpperCase() + " MODE"
            win.tint = tint
            win.visible = true
            anim.restart()
        }
    }

    Rectangle {   // colour wash, strongest at the edges
        id: wash
        anchors.fill: parent
        opacity: 0
        color: "transparent"
        border.width: Math.round(Math.min(win.width, win.height) * 0.08)
        border.color: Theme.alpha(win.tint, 0.55)
        Rectangle { anchors.fill: parent; color: Theme.alpha(win.tint, 0.10) }
    }
    Rectangle {   // scan line
        id: scan
        width: parent.width
        height: 2
        y: 0
        opacity: 0
        color: win.tint
    }
    Text {
        id: label
        anchors.centerIn: parent
        opacity: 0
        text: win.text
        color: win.tint
        font.family: Theme.fontFamily
        font.pixelSize: Math.round(Math.min(win.width, win.height) * 0.05)
        font.bold: true
        font.letterSpacing: Math.round(Math.min(win.width, win.height) * 0.0175)
    }

    SequentialAnimation {
        id: anim
        ParallelAnimation {
            NumberAnimation { target: wash; property: "opacity"; from: 0; to: 1; duration: 120 }
            NumberAnimation { target: label; property: "opacity"; from: 0; to: 1; duration: 160 }
            NumberAnimation { target: scan; property: "opacity"; from: 0; to: 0.9; duration: 80 }
        }
        ParallelAnimation {
            NumberAnimation { target: scan; property: "y"; from: 0; to: win.height; duration: 520; easing.type: Easing.InOutQuad }
            NumberAnimation { target: wash; property: "opacity"; to: 0; duration: 650; easing.type: Easing.InQuad }
            SequentialAnimation {
                PauseAnimation { duration: 300 }
                NumberAnimation { target: label; property: "opacity"; to: 0; duration: 350 }
            }
        }
        ScriptAction { script: { scan.opacity = 0; win.visible = false } }
    }
}
