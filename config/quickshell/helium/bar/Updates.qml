// dnf + Flatpak updates waiting; hidden at 0. Checks 1 min after start, then every 30 min.
// Click: terminal running the update, then re-check.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Pill {
    id: pill
    property int count: 0
    visible: count > 0
    icon: "package"
    label: count
    onCountChanged: if (count > 0) pop.restart()
    SequentialAnimation {
        id: pop
        NumberAnimation { target: pill; property: "scale"; to: 1.12; duration: 120 }
        NumberAnimation { target: pill; property: "scale"; to: 1; duration: 220; easing.type: Easing.OutBack }
    }

    Process {
        id: check
        command: ["sh", "-c", "{ dnf check-upgrade -q 2>/dev/null | awk 'NF==3 && $2 ~ /[0-9]/' ; flatpak remote-ls --updates 2>/dev/null; } | wc -l"]
        stdout: StdioCollector { onStreamFinished: pill.count = Number(text.trim()) || 0 }
    }
    Timer { interval: 60000; running: true; onTriggered: check.running = true }
    Timer { interval: 30 * 60000; running: true; repeat: true; onTriggered: check.running = true }

    Process {
        id: update
        command: ["ghostty", "--gtk-single-instance=false", "--class=TUI.float", "-e", "sh", "-c",
                  "sudo dnf upgrade --refresh; flatpak update; echo; read -p 'Done, press Enter ' _"]
        onExited: check.running = true
    }
    onClicked: update.running = true
}
