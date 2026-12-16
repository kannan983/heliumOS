// The time (live). Click: the globe on your home city, the big home time, then the other cities
// (WorldClockPopup). Right click: 12 h <-> 24 h (saved in bar.json, the drop-down follows). The date is its own button (Clock.qml -> calendar), as in Omarchy.
import QtQuick
import Quickshell
import ".."

Pill {
    id: pill
    ipcName: "worldclock"
    dropdown: popup
    SystemClock { id: clock; precision: SystemClock.Minutes }
    label: Qt.formatTime(clock.date, BarSettings.timeFormat())
    onClicked: popup.visible = !popup.visible
    onRightClicked: BarSettings.hour24 = !BarSettings.hour24
    WorldClockPopup { id: popup; anchorItem: pill; s: pill.s }
}
