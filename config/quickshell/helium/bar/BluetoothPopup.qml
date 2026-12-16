// Bluetooth drop-down: on/off, devices (connected first, battery %), click to (dis)connect.
// Scans for new devices only while open.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import ".."

Popup {
    id: popup
    property var bt
    contentWidth: Math.round(360 * s)
    contentHeight: Math.min(Math.round(520 * s), col.implicitHeight + Math.round(36 * s))
    readonly property var adapter: bt.adapter
    onVisibleChanged: if (adapter && adapter.enabled) adapter.discovering = visible
    readonly property var list: {
        const l = bt.devices.filter(d => d.paired || d.connected || d.name)
        l.sort((a, b) => (b.connected - a.connected) || (b.paired - a.paired) || String(a.name).localeCompare(String(b.name)))
        return l.slice(0, 14)
    }
    function iconFor(d) { const i = String(d.icon || ""); return /headset|audio|headphone/.test(i) ? "headphones" : /keyboard/.test(i) ? "keyboard" : /mouse/.test(i) ? "mouse" : /phone/.test(i) ? "device-mobile" : "bluetooth" }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: Math.round(4 * popup.s)
            Heading {
                s: popup.s; title: "Bluetooth"
                note: !popup.adapter ? "No adapter" : popup.adapter.enabled ? (popup.adapter.discovering ? "Scanning…" : "On") : "Off"
                button: popup.adapter && popup.adapter.enabled ? "bluetooth" : "bluetooth-off"
                buttonOn: !!popup.adapter && popup.adapter.enabled
                onButtonClicked: if (popup.adapter) popup.adapter.enabled = !popup.adapter.enabled
            }
            Repeater {
                model: popup.adapter && popup.adapter.enabled ? popup.list : []
                ListRow {
                    required property var modelData
                    s: popup.s
                    icon: popup.iconFor(modelData)
                    title: modelData.name || modelData.address
                    selected: modelData.connected
                    busy: modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                    sub: busy ? "…" : modelData.connected ? "Connected" : modelData.paired ? "Paired" : "Available"
                    note: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }
        }
    }
}
