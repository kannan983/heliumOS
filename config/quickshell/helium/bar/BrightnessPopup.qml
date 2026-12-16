// Display drop-down: laptop backlight, software dimming of every screen (hyprsunset, for the
// external monitor that ignores DDC), night light toggle.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."

Popup {
    id: popup
    property var br
    contentWidth: Math.round(360 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    property real dim: 1          // hyprsunset gamma 0.3..1
    Process {
        id: readDim
        command: ["hyprctl", "hyprsunset", "gamma"]
        stdout: StdioCollector { onStreamFinished: { const g = parseFloat(text); if (g > 0) popup.dim = g / 100 } }
    }
    onVisibleChanged: if (visible) { br.refresh(); readDim.running = true }
    function setDim(v) {
        dim = Math.max(0.3, v)
        Quickshell.execDetached(["hyprctl", "hyprsunset", "gamma", String(Math.round(dim * 100))])
    }
    component Line: RowLayout {
        property string icon
        property real value
        signal moved(real v)
        Layout.fillWidth: true
        spacing: Math.round(10 * popup.s)
        Glyph { name: parent.icon; size: 17 * popup.s }
        Slider { Layout.fillWidth: true; s: popup.s; value: parent.value; onMoved: v => parent.moved(v) }
        Text { Layout.preferredWidth: Math.round(40 * popup.s); horizontalAlignment: Text.AlignRight; text: Math.round(parent.value * 100) + "%"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s) }
    }
    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(8 * popup.s)
        Heading { s: popup.s; title: "Display" }
        Section { s: popup.s; text: "LAPTOP BACKLIGHT" }
        Line { icon: "brightness-half"; value: popup.br.level; onMoved: v => popup.br.set(v) }
        Section { s: popup.s; text: "SOFTWARE DIMMING (ALL SCREENS)" }
        Line { icon: "sun-low"; value: popup.dim; onMoved: v => popup.setDim(v) }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: Math.round(4 * popup.s)
            spacing: Math.round(8 * popup.s)
            Tile { s: popup.s; icon: "moon"; label: "Night light"; sub: "toggle"; Layout.fillWidth: true; onClicked: Cmd.noctalia("nightlight-force-toggle") }
            Tile { s: popup.s; icon: "refresh"; label: "Reset dimming"; sub: "100%"; Layout.fillWidth: true; onClicked: popup.setDim(1) }
        }
    }
}
