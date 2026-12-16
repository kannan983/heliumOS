// One screen of the lock (lock-shell.qml): blurred wallpaper tinted with the current mode, the
// time and date, the Jarvis orb (main screen only), a password field shared by all screens and a
// status line (mode, battery, agent usage). No screensaver inside the lock (user's choice: ttfx
// plays before the lock; effects here cost battery). After 10 min everything goes black.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
    id: view
    property var lockRoot
    property var screen
    // PHONE (headless VNC screen) counts as main too, so you can unlock from the iPhone
    readonly property bool main: !screen || screen.name !== "eDP-1" || Quickshell.screens.filter(q => q.name !== "PHONE").length === 1
    readonly property real s: Math.max(0.8, Math.min(width, height) / 1100)
    readonly property color accent: Mode.current.color
    focus: true

    // any input wakes it
    MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: lockRoot.poke(); onPressed: { lockRoot.poke(); field.forceActiveFocus() } }

    // ---- background: this screen's wallpaper, blurred and darkened
    property string wallpaper: ""
    Process {
        running: true
        command: ["noctalia", "msg", "wallpaper-get", view.screen ? view.screen.name : ""]
        stdout: StdioCollector { onStreamFinished: view.wallpaper = text.trim() }
    }
    Image {
        id: wall
        anchors.fill: parent
        source: view.wallpaper ? "file://" + view.wallpaper : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent
        source: wall
        blurEnabled: true
        blur: 1.0
        blurMax: 64
        saturation: -0.2
        opacity: lockRoot.blank ? 0 : 1
        Behavior on opacity { NumberAnimation { duration: 1200 } }
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: lockRoot.blank ? 1 : 0.45; Behavior on opacity { NumberAnimation { duration: 1200 } } }
    Rectangle {   // a breath of the mode's colour
        anchors.fill: parent
        color: Qt.rgba(view.accent.r, view.accent.g, view.accent.b, 0.06)
        visible: !lockRoot.blank
    }

    // ---- the lock UI (fades out when the screens go black at 10 min)
    Item {
        id: ui
        anchors.fill: parent
        opacity: lockRoot.blank ? 0 : 1
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 800 } }

        SystemClock { id: clock; precision: SystemClock.Minutes }
        Column {
            id: timeCol
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.10
            spacing: Math.round(4 * view.s)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Math.round(10 * view.s)
                Text {
                    id: timeText
                    text: Qt.formatTime(clock.date, "h:mm AP").split(" ")[0]   // 12 h (h needs AP in the same format)
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(120 * view.s)
                    font.weight: Font.Bold
                }
                Text {
                    anchors.baseline: timeText.baseline
                    text: Qt.formatTime(clock.date, "h:mm AP").split(" ")[1]
                    color: view.accent
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(30 * view.s)
                    font.bold: true
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.date, "dddd, MMMM d")
                color: Theme.text
                opacity: 0.8
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(24 * view.s)
            }
        }

        Jarvis {   // the orb, main screen only (it's the heaviest thing here)
            id: orb
            visible: view.main
            width: Math.round(300 * view.s); height: width
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: timeCol.bottom
            anchors.topMargin: Math.round(30 * view.s)
            running: visible && !lockRoot.blank
            wireColor: Agents.peak >= 0 ? (Agents.peak > 0.5 ? "#ff9f1c" : "#4eba65") : view.accent
            ringColor: view.accent
            dustColor: Qt.lighter(view.accent, 1.3)
            gauges: false
        }

        Column {
            id: login
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: view.main ? orb.bottom : timeCol.bottom
            anchors.topMargin: Math.round((view.main ? 26 : 80) * view.s)
            spacing: Math.round(12 * view.s)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Quickshell.env("USER")
                color: Theme.text
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(18 * view.s)
                font.letterSpacing: 2
            }
            Rectangle {
                id: box
                width: Math.round(380 * view.s); height: Math.round(58 * view.s)
                radius: height / 2
                color: Qt.rgba(0, 0, 0, 0.45)
                border.width: 2
                border.color: lockRoot.message !== "" ? "#ff5555" : field.activeFocus ? view.accent : Qt.rgba(1, 1, 1, 0.2)
                Behavior on border.color { ColorAnimation { duration: 150 } }
                TextInput {
                    id: field
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(24 * view.s); anchors.rightMargin: Math.round(24 * view.s)
                    verticalAlignment: TextInput.AlignVCenter
                    horizontalAlignment: TextInput.AlignHCenter
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    color: Theme.text
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(22 * view.s)
                    font.letterSpacing: 4
                    focus: true
                    enabled: !lockRoot.busy
                    text: lockRoot.password
                    onTextEdited: { lockRoot.password = text; lockRoot.message = ""; lockRoot.poke() }
                    onAccepted: lockRoot.submit()
                    Keys.onEscapePressed: { lockRoot.password = ""; lockRoot.poke() }
                    Keys.onPressed: lockRoot.poke()
                    Component.onCompleted: forceActiveFocus()
                }
                Text {
                    anchors.centerIn: parent
                    visible: field.text === ""
                    text: lockRoot.busy ? "Checking…" : "Enter Password"
                    color: Theme.dim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(17 * view.s)
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: lockRoot.message
                visible: text !== ""
                color: "#ff5555"
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(15 * view.s)
            }
        }

        // status line: mode · battery · agent usage
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Math.round(40 * view.s)
            spacing: Math.round(28 * view.s)
            readonly property var dev: UPower.displayDevice
            readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) : -1
            component Stat: Row {
                property string icon
                property string text
                property color tint: Theme.text
                spacing: Math.round(8 * view.s)
                Text { text: Theme.glyph(parent.icon); font.family: Theme.iconFamily; font.pixelSize: Math.round(18 * view.s); color: parent.tint; anchors.verticalCenter: parent.verticalCenter }
                Text { text: parent.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(15 * view.s); color: Theme.text; opacity: 0.85; anchors.verticalCenter: parent.verticalCenter }
            }
            Stat { icon: Mode.current.icon; text: Mode.current.label; tint: view.accent }
            Stat { visible: parent.pct >= 0; icon: UPower.onBattery ? "battery-2" : "battery-charging"; text: Math.round(parent.pct * 100) + "%" }
            Stat { visible: Agents.session >= 0; icon: "robot"; text: "5h " + Math.round(Agents.session * 100) + "% · week " + Math.round(Math.max(0, Agents.weekly) * 100) + "%" }
        }
    }
}
