// Bluetooth off / on / connected (pulses while a device connects). Click: drop-down. Right: on/off.
import QtQuick
import Quickshell.Bluetooth
import ".."

Pill {
    id: pill
    ipcName: "bluetooth"
    dropdown: popup
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property bool connected: devices.some(d => d.connected)
    readonly property bool connecting: devices.some(d => d.state === BluetoothDeviceState.Connecting)
    icon: !adapter || !adapter.enabled ? "bluetooth-off" : connected ? "bluetooth-connected" : "bluetooth"
    iconColor: adapter && adapter.enabled ? Theme.text : Theme.dim
    SequentialAnimation on opacity {
        running: pill.connecting
        loops: Animation.Infinite
        NumberAnimation { to: 0.35; duration: 450 }
        NumberAnimation { to: 1; duration: 450 }
        onRunningChanged: if (!running) pill.opacity = 1
    }
    onClicked: popup.visible = !popup.visible
    onRightClicked: if (adapter) adapter.enabled = !adapter.enabled
    BluetoothPopup { id: popup; anchorItem: pill; s: pill.s; bt: pill }
}
