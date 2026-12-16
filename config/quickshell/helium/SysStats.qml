pragma Singleton
// CPU and RAM use from /proc every 2 s (no processes spawned). Shared by the orb and the bar.
// historyCpu / historyRam keep the last 30 samples (1 min).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: stats
    property real cpu: 0
    property real ram: 0
    property var historyCpu: []
    property var historyRam: []
    property var cpuPrev: null

    function push(list, v) { const l = list.concat([v]); return l.length > 30 ? l.slice(l.length - 30) : l }

    FileView { id: procStat; path: "/proc/stat"; printErrors: false }
    FileView { id: procMem; path: "/proc/meminfo"; printErrors: false }
    Timer {
        interval: 2000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            procStat.reload(); procMem.reload()
            const f = procStat.text().split("\n")[0].trim().split(/\s+/).slice(1).map(Number)
            const idle = f[3] + f[4], total = f.reduce((a, b) => a + b, 0)
            if (stats.cpuPrev) {
                const dt = total - stats.cpuPrev.total
                if (dt > 0) stats.cpu = 1 - (idle - stats.cpuPrev.idle) / dt
            }
            stats.cpuPrev = { idle, total }
            const m = procMem.text()
            const kb = k => Number((m.match(new RegExp(k + ":\\s+(\\d+)")) || [0, 0])[1])
            const memTotal = kb("MemTotal")
            if (memTotal > 0) stats.ram = 1 - kb("MemAvailable") / memTotal
            stats.historyCpu = stats.push(stats.historyCpu, stats.cpu)
            stats.historyRam = stats.push(stats.historyRam, stats.ram)
        }
    }
}
