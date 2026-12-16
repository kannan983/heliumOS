// Date (the calendar button). Click: calendar (Omarchy's panel, CalendarPopup.qml). Right click:
// next date format (saved). The time is its own button next to it (WorldClock.qml: globe + cities).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."
import "DateUtil.js" as DateUtil

Pill {
    id: pill
    // {W} = ISO week number
    readonly property var formats: [
        "dddd MMMM d yyyy",
        "dddd MMMM d",
        "ddd d MMM",
        "d MMMM  W{W}  yyyy",
        "yyyy-MM-dd"
    ]
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // laptop: always the short date (right click still cycles on the external monitor)
    readonly property string fmt: pill.screen && pill.screen.name === "eDP-1" ? "ddd, MMM d" : formats[BarSettings.clockFormat % formats.length]
    // dynamic island, agent part: when Claude / Codex goes quiet the clock morphs into
    // "Agent finished your task": the pill widens, a soft light sweeps across twice,
    // a faint accent wash, then it shrinks back to the clock after 6 s.
    property bool flash: false
    function celebrate() { flash = true; flashTimer.restart(); sweep.restart() }
    Connections { target: Agents; function onFinished() { pill.celebrate() } }
    Timer { id: flashTimer; interval: 6000; onTriggered: pill.flash = false }
    icon: flash ? "sparkles" : "calendar"
    // blend toward the theme accent instead of shouting it
    iconColor: Qt.tint(Theme.text, Theme.alpha(Theme.accent, 0.55))
    labelColor: flash ? Qt.tint(Theme.text, Theme.alpha(Theme.accent, 0.35)) : Theme.text
    label: flash ? "Agent finished your task" : Qt.formatDateTime(clock.date, fmt.replace("{W}", "'" + DateUtil.isoWeek(clock.date) + "'"))

    overlay: [
        Rectangle {   // soft accent wash while flashing
            anchors.fill: parent
            color: Theme.accent
            opacity: pill.flash ? 0.07 : 0
            Behavior on opacity { NumberAnimation { duration: 600; easing.type: Easing.InOutSine } }
        },
        Rectangle {   // the shimmer band
            id: shimmer
            visible: pill.flash
            width: pill.width * 0.35
            height: pill.height
            x: -width
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Theme.alpha(Theme.text, 0.10) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            NumberAnimation on x {
                id: sweep
                running: false
                from: -shimmer.width; to: pill.width
                duration: 2000
                loops: 2
                easing.type: Easing.InOutSine
            }
        }
    ]
    Behavior on implicitWidth { NumberAnimation { duration: 250; easing.type: Easing.OutCubic } }

    Connections {
        target: BarIpc
        function onToggled(name) {
            if (name === "calendar" && pill.screen && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === pill.screen.name)
            {
                if (!calendar.visible) calendar.ipcOpen = true
                calendar.visible = !calendar.visible
            }
        }
    }
    onClicked: calendar.visible = !calendar.visible
    onRightClicked: BarSettings.clockFormat = (BarSettings.clockFormat + 1) % formats.length

    CalendarPopup { id: calendar; anchorItem: pill; s: pill.s }
}
