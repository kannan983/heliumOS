// Battery drop-down: charge, state, time to full / empty, health, power profile (tlp-pd via the
// standard PowerProfiles D-Bus service).
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import ".."

Popup {
    id: popup
    property var bat
    contentWidth: Math.round(360 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    readonly property var dev: bat.dev
    readonly property var battery: UPower.devices.values.find(d => d.isLaptopBattery) ?? null
    property string profile: ""
    function hm(sec) { sec = Math.round(sec / 60); return Math.floor(sec / 60) + " h " + (sec % 60) + " min" }

    Process {
        id: getProfile
        command: ["busctl", "--system", "get-property", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile"]
        stdout: StdioCollector { onStreamFinished: popup.profile = (text.match(/"(.*)"/) || [0, ""])[1] }
    }
    function setProfile(p) {
        profile = p
        setP.command = ["busctl", "--system", "set-property", "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles", "ActiveProfile", "s", p]
        setP.running = true
    }
    Process { id: setP; onExited: getProfile.running = true }
    onVisibleChanged: if (visible) getProfile.running = true

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(8 * popup.s)
        Heading { s: popup.s; title: "Battery"; note: Math.round(popup.bat.pct * 100) + "%" }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: Math.round(8 * popup.s); radius: height / 2
            color: Theme.alpha(Theme.text, 0.15)
            Rectangle { width: parent.width * popup.bat.pct; height: parent.height; radius: parent.radius; color: popup.bat.pct <= 0.12 ? Theme.bad : popup.bat.charging ? Theme.good : Theme.accent }
        }
        Text {
            color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
            text: !popup.dev ? "" : popup.bat.charging ? "Charging" + (popup.dev.timeToFull > 0 ? " · full in " + popup.hm(popup.dev.timeToFull) : "")
                : popup.bat.plugged ? "Plugged in" + (popup.bat.pct > 0.95 ? " · full" : "")
                : "On battery" + (popup.dev.timeToEmpty > 0 ? " · " + popup.hm(popup.dev.timeToEmpty) + " left" : "")
        }
        Text {
            visible: !!popup.battery && popup.battery.healthSupported
            color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
            text: popup.battery ? "Health " + Math.round(popup.battery.healthPercentage) + "% of design capacity" : ""
        }
        Section { s: popup.s; text: "POWER PROFILE"; Layout.topMargin: Math.round(4 * popup.s); visible: popup.profile !== "" }
        RowLayout {
            visible: popup.profile !== ""
            Layout.fillWidth: true
            spacing: Math.round(8 * popup.s)
            Tile { s: popup.s; Layout.fillWidth: true; icon: "leaf"; label: "Saver"; on: popup.profile === "power-saver"; onClicked: popup.setProfile("power-saver") }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "scale"; label: "Balanced"; on: popup.profile === "balanced"; onClicked: popup.setProfile("balanced") }
            Tile { s: popup.s; Layout.fillWidth: true; icon: "bolt"; label: "Performance"; on: popup.profile === "performance"; onClicked: popup.setProfile("performance") }
        }
    }
}
