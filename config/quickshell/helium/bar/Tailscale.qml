// Tailscale data for the Net glyph (Net.qml): state, this machine, devices, start / stop.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: pill
    visible: false
    property bool open: false      // Net's drop-down is showing: poll faster
    property string state: ""
    property var self_: null       // { name, dns, ip }
    property var peers: []         // [{ name, online, os, ip }]
    property bool switching: toggle.running
    readonly property bool up: state === "Running"
    readonly property bool needsLogin: state === "NeedsLogin" || state === "NeedsMachineAuth"

    function poll() { if (!status.running) status.running = true }
    Process {
        id: status
        command: ["tailscale", "status", "--json"]
        stdout: StdioCollector {
            onStreamFinished: {
                let r
                try { r = JSON.parse(text) } catch (e) { pill.state = ""; return }
                pill.state = r.BackendState || ""
                const me = r.Self || {}
                pill.self_ = { name: me.HostName || "", dns: (me.DNSName || "").replace(/\.$/, ""), ip: (me.TailscaleIPs || [])[0] || "" }
                const list = Object.values(r.Peer || {}).map(p => ({ name: p.HostName, online: !!p.Online, os: p.OS || "", ip: (p.TailscaleIPs || [])[0] || "" }))
                list.sort((a, b) => (b.online - a.online) || a.name.localeCompare(b.name))
                pill.peers = list
            }
        }
    }
    // every 5 s while open, every 30 s otherwise (the icon only needs the state)
    Timer { interval: pill.open ? 5000 : 30000; repeat: true; running: true; triggeredOnStart: true; onTriggered: pill.poll() }

    Process {
        id: toggle
        command: ["tailscale", pill.up ? "down" : "up"]
        stderr: StdioCollector { id: toggleErr }
        onExited: code => { pill.error = code === 0 ? "" : (toggleErr.text.trim() || "tailscale failed"); pill.poll() }
    }
    property string error: ""
    function flip() { if (!toggle.running) toggle.running = true }
}
