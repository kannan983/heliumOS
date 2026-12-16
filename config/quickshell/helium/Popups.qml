pragma Singleton
// The one open bar drop-down. Opening another closes it; ClickCatcher closes it on a click
// anywhere else (Hyprland's focus grab doesn't fire for clicks on the bar or the desktop).
import QtQuick
import Quickshell

Singleton {
    property var current: null
    function close() { if (current) current.visible = false }
}
