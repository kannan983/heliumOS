pragma Singleton
// Notifications seen on D-Bus. Noctalia stays the notification service (popups, history, actions);
// this only listens (dbus-monitor) so the bar can show an unread dot and a recent list.
//   items: newest first, max 30 { app, summary, body, time }   unread: since the drop-down was opened
//   dnd: Noctalia's do-not-disturb state
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: n
    property var items: []
    property int unread: 0
    property bool dnd: false
    signal arrived()

    property bool collecting: false
    property string buf: ""
    function parse(block) {
        // args in order: app, replaces_id, icon, summary, body (strings may span lines)
        const strs = []
        const re = /string "([\s\S]*?)"\n(?=\s*(?:string|uint32|array|int32|$))/g
        let m
        while ((m = re.exec(block + "\n")) && strs.length < 4) strs.push(m[1])
        if (strs.length < 4) return
        const it = { app: strs[0] || "App", summary: strs[2], body: strs[3].replace(/<[^>]*>/g, ""), time: new Date() }
        if (!it.summary && !it.body) return
        n.items = [it].concat(n.items).slice(0, 30)
        n.unread++
        n.arrived()
    }
    Process {
        running: true
        // setpriv --pdeathsig: dies with Quickshell (dbus-monitor is silent between notifications,
        // so it would never notice its reader is gone and would outlive a restart)
        command: ["setpriv", "--pdeathsig", "TERM", "dbus-monitor", "--session", "type='method_call',interface='org.freedesktop.Notifications',member='Notify'"]
        stdout: SplitParser {
            onRead: line => {
                if (line.indexOf("member=Notify") >= 0) { n.collecting = true; n.buf = ""; return }
                if (!n.collecting) return
                if (/^\s*array \[/.test(line)) { n.collecting = false; n.parse(n.buf); return }
                n.buf += line + "\n"
            }
        }
    }
    function markRead() { unread = 0 }
    function clear() { items = []; unread = 0 }

    Process {
        id: dndCheck
        command: ["noctalia", "msg", "notification-dnd-status"]
        stdout: StdioCollector { onStreamFinished: n.dnd = text.trim() === "on" }
    }
    function refreshDnd() { dndCheck.running = true }
    function toggleDnd() { Cmd.noctalia("notification-dnd-toggle"); dndTimer.restart() }
    Timer { id: dndTimer; interval: 300; onTriggered: n.refreshDnd() }
    Component.onCompleted: refreshDnd()
}
