// Laptop backlight %. Scroll: backlight (Noctalia OSD); hold Ctrl + scroll: software dimming of
// every screen (helium-dim / hyprsunset). Click: drop-down with both sliders + night light.
import QtQuick
import Quickshell
import Quickshell.Io
import ".."

Pill {
    id: pill
    ipcName: "brightness"
    dropdown: popup
    property real level: 0
    icon: "brightness-half"
    label: Math.round(level * 100) + "%"

    FileView { id: cur; path: "/sys/class/backlight/intel_backlight/brightness"; printErrors: false }
    FileView { id: max; path: "/sys/class/backlight/intel_backlight/max_brightness"; printErrors: false }
    function refresh() {
        cur.reload(); max.reload()
        level = (Number(cur.text()) || 0) / (Number(max.text()) || 1)
    }
    // sysfs can't be watched: 2 s while open, 10 s otherwise (scrolling refreshes right away)
    Timer { interval: popup.visible ? 2000 : 10000; repeat: true; running: true; triggeredOnStart: true; onTriggered: pill.refresh() }
    function set(v) {
        level = v
        Quickshell.execDetached(["brightnessctl", "-q", "set", Math.max(1, Math.round(v * 100)) + "%"])
    }
    onClicked: popup.visible = !popup.visible
    onScrolled: step => {
        if (Input.ctrlHeld) Cmd.sh("helium-dim " + (step > 0 ? "up" : "down"))
        else Cmd.noctalia(step > 0 ? "brightness-up" : "brightness-down", "eDP-1")
        refreshSoon.restart()
    }
    Timer { id: refreshSoon; interval: 300; onTriggered: pill.refresh() }
    BrightnessPopup { id: popup; anchorItem: pill; s: pill.s; br: pill }
}
