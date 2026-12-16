// Wi-Fi drop-down: on/off, networks by signal (scans only while open). Click a network to
// connect; a secured one you haven't used before asks for its password here.
import QtQuick
import QtQuick.Layouts
import Quickshell.Networking
import qs.Ui
import ".."

Popup {
    id: popup
    property var w
    contentWidth: Math.round(360 * s)
    contentHeight: Math.min(Math.round(560 * s), col.implicitHeight + Math.round(36 * s))
    keyboard: true                    // typing (password / keys)
    property var asking: null       // the network waiting for a password
    onVisibleChanged: { if (w.wifi) w.wifi.scannerEnabled = visible; if (!visible) asking = null }
    readonly property var list: {
        const seen = {}, l = []
        for (const n of w.nets) { if (!n.name || seen[n.name]) continue; seen[n.name] = true; l.push(n) }
        l.sort((a, b) => (b.connected - a.connected) || (b.signalStrength - a.signalStrength))
        return l.slice(0, 12)
    }
    function bars(sig) { return sig > 0.66 ? "wifi" : sig > 0.33 ? "wifi-2" : "wifi-1" }
    function pick(n) {
        if (n.connected) { n.disconnect(); return }
        if (!n.known && n.security !== WifiSecurityType.Open) { asking = n; pass.text = ""; pass.forceActiveFocus(); return }
        n.connect()
    }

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
                s: popup.s; title: "Wi-Fi"
                note: !Networking.wifiEnabled ? "Off" : popup.w.net ? popup.w.net.name : "Not connected"
                button: Networking.wifiEnabled ? "wifi" : "wifi-off"; buttonOn: Networking.wifiEnabled
                onButtonClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            }
            Repeater {
                model: Networking.wifiEnabled ? popup.list : []
                ListRow {
                    required property var modelData
                    s: popup.s
                    icon: popup.bars(modelData.signalStrength)
                    title: modelData.name
                    selected: modelData.connected
                    busy: modelData.stateChanging
                    sub: busy ? "…" : modelData.connected ? "Connected" : modelData.known ? "Saved" : modelData.security === WifiSecurityType.Open ? "Open" : "Secured"
                    onClicked: popup.pick(modelData)
                }
            }
            // password for a new secured network
            RowLayout {
                visible: popup.asking !== null
                Layout.fillWidth: true
                Layout.topMargin: Math.round(6 * popup.s)
                TextField {
                    id: pass
                    Layout.fillWidth: true
                    password: true
                    placeholderText: popup.asking ? "Password for " + popup.asking.name : ""
                    onAccepted: { if (popup.asking && text) popup.asking.connectWithPsk(text); popup.asking = null }
                    Keys.onEscapePressed: popup.asking = null
                }
            }
        }
    }
}
