// Internet speed test data for the Net glyph (Net.qml); uses Ookla's speedtest CLI (~/.local/bin/speedtest, from
// install.speedtest.net; speedtest-cli from dnf got only far-away servers). Takes ~20-30 s;
// the last result stays; a notification says the result when it finishes.
// Also the disk test (helium-disk-speedtest, ~20 s): read / write MB/s of the NVMe.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Item {
    id: pill
    visible: false
    signal done()
    property bool running: test.running
    property var result: null       // { down, up, ping, server, isp, time }
    property string error: ""

    function run() { if (!test.running) { error = ""; test.running = true } }

    property bool diskRunning: disk.running
    property var diskResult: null   // { model, read, write, time }
    function runDisk() { if (!disk.running) disk.running = true }
    Process {
        id: disk
        command: ["helium-disk-speedtest"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = {}
                for (const l of text.trim().split("\n")) { const i = l.indexOf(" "); if (i > 0) r[l.slice(0, i)] = l.slice(i + 1) }
                if (!r.read || !r.write) { pill.diskResult = null; return }
                pill.diskResult = { model: r.disk || "", read: Number(r.read), write: Number(r.write), time: new Date() }
                Quickshell.execDetached(["notify-send", "-a", "Disk test", "-i", "drive-harddisk", "Disk test done",
                    r.read + " MB/s read · " + r.write + " MB/s write"])
            }
        }
    }
    Process {
        id: test
        command: ["speedtest", "--accept-license", "--accept-gdpr", "-f", "json"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const r = JSON.parse(text)
                    pill.result = { down: r.download.bandwidth * 8 / 1e6, up: r.upload.bandwidth * 8 / 1e6, ping: r.ping.latency,
                                    server: r.server.name + ", " + r.server.location, isp: r.isp, time: new Date() }
                    Quickshell.execDetached(["notify-send", "-a", "Speed test", "-i", "network-transmit-receive", "Speed test done",
                        Math.round(pill.result.down) + " Mbps down · " + Math.round(pill.result.up) + " up · ping " + Math.round(pill.result.ping) + " ms"])
                    pill.done()
                } catch (e) { pill.error = "Speed test failed (no connection?)" }
            }
        }
    }
}
