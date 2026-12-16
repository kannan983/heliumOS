// Keep awake is on (Super+Ctrl+I / Control Center): a coffee cup, only while on. Click: turn it off.
import QtQuick
import ".."

Pill {
    visible: Awake.on
    icon: "coffee"
    iconColor: Theme.warn
    onClicked: Awake.off()
}
