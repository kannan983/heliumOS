// Power menu drop-down. Log out / restart / shut down ask for a second click (they close every
// window first via helium-session, so apps like Brave save their session).
import QtQuick
import QtQuick.Layouts
import Quickshell
import ".."

Popup {
    id: popup
    contentWidth: Math.round(260 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    property string armed: ""
    onVisibleChanged: armed = ""
    Timer { id: disarm; interval: 3000; onTriggered: popup.armed = "" }
    function act(id, cmd, confirm) {
        if (confirm && armed !== id) { armed = id; disarm.restart(); return }
        visible = false
        Quickshell.execDetached(cmd)
    }
    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(2 * popup.s)
        Heading { s: popup.s; title: "Power" }
        ListRow { s: popup.s; icon: "lock"; title: "Lock"; onClicked: popup.act("lock", ["helium-lock"], false) }
        ListRow { s: popup.s; icon: "player-pause"; title: "Suspend"; onClicked: popup.act("suspend", ["systemctl", "suspend"], false) }
        ListRow { s: popup.s; icon: "logout"; title: popup.armed === "logout" ? "Click again to log out" : "Log out"; selected: popup.armed === "logout"; onClicked: popup.act("logout", ["helium-session", "logout"], true) }
        ListRow { s: popup.s; icon: "refresh"; title: popup.armed === "reboot" ? "Click again to restart" : "Restart"; selected: popup.armed === "reboot"; onClicked: popup.act("reboot", ["helium-session", "reboot"], true) }
        ListRow { s: popup.s; icon: "power"; title: popup.armed === "poweroff" ? "Click again to shut down" : "Shut down"; selected: popup.armed === "poweroff"; onClicked: popup.act("poweroff", ["helium-session", "poweroff"], true) }
    }
}
