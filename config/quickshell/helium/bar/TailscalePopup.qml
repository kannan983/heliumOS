// Tailscale drop-down: status + start/stop, this machine (click the IP to copy), devices.
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

Popup {
    id: popup
    property var ts
    contentWidth: Math.round(360 * s)
    contentHeight: Math.min(Math.round(560 * s), col.implicitHeight + Math.round(36 * s))
    property bool copied: false
    Timer { id: copiedTimer; interval: 1500; onTriggered: popup.copied = false }
    function osIcon(os) { return /android|ios/i.test(os) ? "device-mobile" : /windows|mac/i.test(os) ? "device-desktop" : "server" }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: col
            width: parent.width
            spacing: Math.round(6 * popup.s)
            Heading {
                s: popup.s; title: "Tailscale"
                note: popup.ts.switching ? "…" : popup.ts.up ? "Connected" : popup.ts.state || "Not running"
                button: popup.ts.up ? "player-stop" : "player-play"; buttonOn: popup.ts.up
                onButtonClicked: popup.ts.flip()
            }
            Text { visible: popup.ts.error !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: popup.ts.error + "\nFirst time? sudo tailscale set --operator=$USER"; color: Theme.bad; font.family: Theme.fontFamily; font.pixelSize: Math.round(11 * popup.s) }
            ListRow {
                s: popup.s; icon: "device-laptop"
                title: popup.ts.self_ ? popup.ts.self_.name + " (this device)" : "This device"
                sub: popup.ts.self_ ? (popup.copied ? "Copied " + popup.ts.self_.ip : popup.ts.self_.ip + "  ·  " + popup.ts.self_.dns) : ""
                note: popup.copied ? "" : "copy IP"
                onClicked: if (popup.ts.self_ && popup.ts.self_.ip) { Quickshell.execDetached(["wl-copy", popup.ts.self_.ip]); popup.copied = true; copiedTimer.restart() }
            }
            Section { s: popup.s; text: "DEVICES"; Layout.topMargin: Math.round(6 * popup.s) }
            Repeater {
                model: popup.ts.peers
                ListRow {
                    required property var modelData
                    s: popup.s
                    icon: popup.osIcon(modelData.os)
                    title: modelData.name
                    sub: modelData.ip
                    note: modelData.online ? "online" : "offline"
                    opacity: modelData.online ? 1 : 0.5
                    onClicked: Quickshell.execDetached(["wl-copy", modelData.ip])
                }
            }
        }
    }
}
