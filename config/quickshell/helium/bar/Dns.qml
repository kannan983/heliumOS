// DNS switcher data for the Net glyph (Net.qml; port of nightwatch75/dns-switcher). Each provider
// has a colour: the Net glyph's arc shows the one in use. Applies to the active Wi-Fi / Ethernet
// connection with nmcli (con mod + device reapply, the connection never drops).
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: pill
    visible: false
    readonly property var providers: [
        { id: "default",    label: "Default (ISP)", ip: "",                              glyph: "router",       color: "" },
        { id: "google",     label: "Google",        ip: "8.8.8.8 8.8.4.4",               glyph: "brand-google", color: "#4285f4" },
        { id: "cloudflare", label: "Cloudflare",    ip: "1.1.1.1 1.0.0.1",               glyph: "cloud",        color: "#f38020" },
        { id: "opendns",    label: "OpenDNS",       ip: "208.67.222.222 208.67.220.220", glyph: "world",        color: "#2dd4bf" },
        { id: "adguard",    label: "AdGuard",       ip: "94.140.14.14 94.140.15.15",     glyph: "shield-check", color: "#68bc71" },
        { id: "quad9",      label: "Quad9",         ip: "9.9.9.9 149.112.112.112",       glyph: "lock",         color: "#a855f7" }
    ]
    property var con: null          // { type, device, uuid, name }
    property string current: ""     // provider id, "custom" if unknown servers
    property string servers: ""     // what the connection uses right now
    property bool busy: false
    property string error: ""
    readonly property var active: providers.find(p => p.id === current) ?? null

    // a check already running may have started before a switch: run once more after it
    property bool again: false
    function detect() { if (check.running) again = true; else check.running = true }
    Process {
        id: check
        onExited: if (pill.again) { pill.again = false; running = true }
        // active Wi-Fi / Ethernet connection, its manual DNS, and the DNS actually in use
        command: ["sh", "-c", "c=$(LC_ALL=C nmcli -t -f TYPE,DEVICE,UUID,NAME connection show --active | grep -E '^(802-11-wireless|802-3-ethernet):' | head -1); "
                  + "echo \"$c\"; u=$(echo \"$c\" | cut -d: -f3); d=$(echo \"$c\" | cut -d: -f2); "
                  + "[ -n \"$u\" ] && LC_ALL=C nmcli -g ipv4.dns,ipv4.ignore-auto-dns connection show uuid \"$u\"; "
                  + "[ -n \"$d\" ] && LC_ALL=C nmcli -g IP4.DNS device show \"$d\" | tr '\\n' ' '"]
        stdout: StdioCollector {
            onStreamFinished: {
                const l = text.split("\n")
                const f = (l[0] || "").split(":")
                pill.con = f.length >= 4 ? { type: f[0], device: f[1], uuid: f[2], name: f.slice(3).join(":") } : null
                const manual = (l[1] || "").replace(/,/g, " ").trim(), ignore = (l[2] || "").trim() === "yes"
                pill.servers = (l[3] || "").replace(/\|/g, " ").trim()
                const hit = pill.providers.find(p => p.ip && manual && p.ip.split(" ")[0] === manual.split(" ")[0])
                pill.current = !manual && !ignore ? "default" : hit ? hit.id : "custom"
            }
        }
    }
    Timer { interval: 60000; repeat: true; running: true; triggeredOnStart: true; onTriggered: pill.detect() }

    function apply(p) {
        if (!con || busy) return
        busy = true; error = ""
        apply_.command = ["sh", "-c", "nmcli connection modify uuid \"$1\" ipv4.dns \"$2\" ipv4.ignore-auto-dns \"$3\" && nmcli device reapply \"$4\"", "sh",
                          con.uuid, p.ip, p.ip ? "yes" : "no", con.device]
        apply_.running = true
    }
    Process {
        id: apply_
        stderr: StdioCollector { id: applyErr }
        onExited: code => { pill.busy = false; if (code !== 0) pill.error = applyErr.text.trim() || "nmcli failed"; pill.detect() }
    }

}
