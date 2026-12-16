// Control center drop-down: quick toggles, volume + backlight sliders, shortcuts.
// Night light is a toggle only (Noctalia can't report its state); keep awake via helium-awake (Awake.qml).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import ".."

Popup {
    id: popup
    property var brightness       // the Brightness pill (level + set)
    contentWidth: Math.round(380 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    onVisibleChanged: if (visible) { Notifs.refreshDnd(); if (brightness) brightness.refresh() }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(10 * popup.s)
        Heading { s: popup.s; title: "Control center" }
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            columnSpacing: Math.round(8 * popup.s); rowSpacing: Math.round(8 * popup.s)
            Tile { s: popup.s; Layout.fillWidth: true; icon: Networking.wifiEnabled ? "wifi" : "wifi-off"; label: "Wi-Fi"; on: Networking.wifiEnabled; onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
            Tile { s: popup.s; Layout.fillWidth: true; icon: popup.adapter && popup.adapter.enabled ? "bluetooth" : "bluetooth-off"; label: "Bluetooth"; on: !!popup.adapter && popup.adapter.enabled; onClicked: if (popup.adapter) popup.adapter.enabled = !popup.adapter.enabled }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "bell-off"; label: "Do not disturb"; on: Notifs.dnd; onClicked: Notifs.toggleDnd() }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "moon"; label: "Night light"; sub: "toggle"; onClicked: Cmd.noctalia("nightlight-force-toggle") }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "coffee"; label: "Keep awake"; sub: Awake.on ? "on" : "off"; on: Awake.on; onClicked: Awake.toggle() }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "palette"; label: "Themes"; onClicked: { popup.visible = false; Cmd.noctalia("panel-toggle", "helium/themes:panel") } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * popup.s)
            Glyph { name: "volume"; size: 17 * popup.s }
            Slider { Layout.fillWidth: true; s: popup.s; max: 1.5; value: popup.sink && popup.sink.audio ? popup.sink.audio.volume : 0; onMoved: v => { if (popup.sink && popup.sink.audio) popup.sink.audio.volume = v } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * popup.s)
            Glyph { name: "brightness-half"; size: 17 * popup.s }
            Slider { Layout.fillWidth: true; s: popup.s; value: popup.brightness ? popup.brightness.level : 0; onMoved: v => { if (popup.brightness) popup.brightness.set(v) } }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(8 * popup.s)
            Tile { s: popup.s; Layout.fillWidth: true; implicitHeight: Math.round(44 * popup.s); icon: "camera"; label: "Screenshot"; onClicked: { popup.visible = false; Cmd.noctalia("screenshot-region") } }
            Tile { s: popup.s; Layout.fillWidth: true; implicitHeight: Math.round(44 * popup.s); icon: "lock"; label: "Lock"; onClicked: { popup.visible = false; Quickshell.execDetached(["helium-lock"]) } }
            Tile { s: popup.s; Layout.fillWidth: true; implicitHeight: Math.round(44 * popup.s); icon: "settings"; label: "Settings"; onClicked: { popup.visible = false; Cmd.noctalia("settings-open") } }
        }
    }
}
