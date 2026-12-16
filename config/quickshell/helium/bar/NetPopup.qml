// Net drop-down: Tailscale (on/off, this device, devices), DNS providers, speed test.
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

Popup {
    id: popup
    property var net
    readonly property var ts: net.ts
    readonly property var dns: net.dns
    readonly property var st: net.st
    contentWidth: Math.round(380 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    function sp(v) { return Math.round(v * s) }
    component Small: Text { color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: popup.sp(12); wrapMode: Text.WordWrap; Layout.fillWidth: true }
    property bool copied: false
    Timer { id: copiedTimer; interval: 1500; onTriggered: popup.copied = false }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: popup.sp(8)

        // ---- Tailscale ----
        Heading {
            s: popup.s; title: "Tailscale"
            note: popup.ts.switching ? "…" : popup.ts.up ? "Connected" : popup.ts.state || "Not running"
            button: popup.ts.up ? "player-stop" : "player-play"; buttonOn: popup.ts.up
            onButtonClicked: popup.ts.flip()
        }
        Small { visible: popup.ts.error !== ""; text: popup.ts.error + "\nFirst time? sudo tailscale set --operator=$USER"; color: Theme.bad }
        ListRow {
            visible: popup.ts.up
            s: popup.s; icon: "device-laptop"
            title: popup.ts.self_ ? popup.ts.self_.name + " (this device)" : "This device"
            sub: popup.ts.self_ ? (popup.copied ? "Copied " + popup.ts.self_.ip : popup.ts.self_.ip) : ""
            note: popup.copied ? "" : "copy IP"
            onClicked: if (popup.ts.self_ && popup.ts.self_.ip) { Quickshell.execDetached(["wl-copy", popup.ts.self_.ip]); popup.copied = true; copiedTimer.restart() }
        }
        ListRow {
            visible: popup.ts.peers.length > 0
            s: popup.s; icon: "grid-dots"
            title: popup.ts.peers.filter(p => p.online).length + " of " + popup.ts.peers.length + " devices online"
            onClicked: popup.net.openTailscale()   // full device list
        }

        // ---- DNS ----
        Section { s: popup.s; text: "DNS"; Layout.topMargin: popup.sp(6) }
        RowLayout {
            Layout.fillWidth: true
            spacing: popup.sp(8)
            Repeater {
                model: popup.dns.providers
                Rectangle {
                    required property var modelData
                    readonly property bool on: popup.dns.current === modelData.id
                    readonly property color tint: modelData.color ? modelData.color : Theme.text
                    Layout.fillWidth: true
                    implicitHeight: popup.sp(40)
                    radius: popup.sp(10)
                    color: on ? Theme.alpha(tint, 0.22) : cm.containsMouse ? Theme.capsuleHover : Theme.alpha(Theme.text, 0.05)
                    border.width: on ? 1.5 : 0
                    border.color: tint
                    Glyph { anchors.centerIn: parent; name: modelData.glyph; size: 17 * popup.s; color: parent.on || cm.containsMouse ? parent.tint : Theme.dim }
                    MouseArea { id: cm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; enabled: !popup.dns.busy; onClicked: popup.dns.apply(modelData) }
                }
            }
        }
        Small {
            text: (popup.dns.busy ? "Switching…" : popup.dns.active ? popup.dns.active.label : popup.dns.current === "custom" ? "Custom servers" : "…")
                + (popup.dns.servers ? "  ·  " + popup.dns.servers : "")
                + (popup.dns.con ? "  ·  " + popup.dns.con.name : "  ·  no Wi-Fi or Ethernet connection")
        }
        Small { visible: popup.dns.error !== ""; text: popup.dns.error; color: Theme.bad }

        // ---- Speed test ----
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: popup.sp(6)
            Section { s: popup.s; text: "SPEED TEST"; Layout.fillWidth: true }
            Rectangle {
                implicitWidth: runText.implicitWidth + popup.sp(24); implicitHeight: popup.sp(28); radius: height / 2
                color: popup.st.running ? Theme.alpha(Theme.accent, 0.18) : rm.containsMouse ? Theme.capsuleHover : Theme.alpha(Theme.text, 0.08)
                Text { id: runText; anchors.centerIn: parent; text: popup.st.running ? "Testing…" : "Run"; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: popup.sp(13) }
                MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.st.run() }
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: popup.sp(12)
            Repeater {
                model: [
                    { unit: "Mbps down", v: popup.st.result ? popup.st.result.down.toFixed(1) : "–" },
                    { unit: "Mbps up",   v: popup.st.result ? popup.st.result.up.toFixed(1) : "–" },
                    { unit: "ms ping",   v: popup.st.result ? Math.round(popup.st.result.ping) : "–" }
                ]
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 0
                    Text { text: modelData.v; color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: popup.sp(22); font.bold: true }
                    Small { text: modelData.unit }
                }
            }
        }
        Small {
            color: popup.st.error ? Theme.bad : Theme.dim
            text: popup.st.error ? popup.st.error
                : popup.st.running ? "Measuring ping, download and upload (about 20-30 s)…"
                : popup.st.result ? popup.st.result.server + "  ·  " + Qt.formatTime(popup.st.result.time, "h:mm AP")
                : "Right-click the icon to run a test."
        }
        ListRow {   // disk speed (the NVMe), same idea as the network test
            s: popup.s
            icon: "device-sd-card"
            busy: popup.st.diskRunning
            title: popup.st.diskRunning ? "Disk: testing…"
                 : popup.st.diskResult ? "Disk " + popup.st.diskResult.read + " MB/s read · " + popup.st.diskResult.write + " write"
                 : "Disk speed"
            sub: popup.st.diskRunning ? "about 20 s" : popup.st.diskResult ? popup.st.diskResult.model + "  ·  " + Qt.formatTime(popup.st.diskResult.time, "h:mm AP") : ""
            note: popup.st.diskRunning ? "" : "run"
            onClicked: popup.st.runDisk()
        }
    }
}
