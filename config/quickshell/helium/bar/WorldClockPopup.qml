// The time button's drop-down: the elsewhen globe (bar/elsewhen/Globe.qml, unchanged: drag to
// spin, click a city) on home, the big home time under it, then a row per other city (local
// time, offset, day/night). Loaded only while open.
// Cities: edit the list below. zone = `timedatectl list-timezones`; lat/lon place them on the globe.
// Home = the system timezone. Pick a city on the globe (click or "Jump to a city") and "Make it my
// timezone" runs timedatectl set-timezone (Noctalia's password prompt); the city is remembered as
// home in ~/.config/helium/home-city.json.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".."
import "elsewhen/Model.js" as EModel

Popup {
    id: root
    contentWidth: sp(400)
    contentHeight: col.implicitHeight + sp(36)
    keyboard: true                    // the globe's "Jump to a city" field needs typing
    function sp(v) { return Math.round(v * s) }

    readonly property var cities: [
        { name: "Dubai",     zone: "Asia/Dubai",       lat: 25.20, lon: 55.27, home: true },
        { name: "Chennai",   zone: "Asia/Kolkata",     lat: 13.08, lon: 80.27 },
        { name: "Singapore", zone: "Asia/Singapore",   lat: 1.29,  lon: 103.85 },
        { name: "Amsterdam", zone: "Europe/Amsterdam", lat: 52.37, lon: 4.90 }
    ]
    property var offsets: ({})        // zone -> seconds east of UTC
    property int localOffset: 0
    readonly property color fg: Theme.text

    onVisibleChanged: if (visible) { picked = null; probe.running = true; zoneNow.running = true; if (zoneCatalog === "") catalog.running = true }
    // the globe's "Jump to a city" searches this (elsewhen's Panel does the same)
    property string zoneCatalog: ""
    readonly property var jumpOptions: EModel.zoneOptions(zoneCatalog, [])
    Process {
        id: catalog
        command: ["sh", "-c", "timedatectl list-timezones 2>/dev/null || find /usr/share/zoneinfo -type f -printf '%P\\n' | grep / | sort"]
        stdout: StdioCollector { onStreamFinished: root.zoneCatalog = text }
    }
    // home = the system timezone: a listed city, else the city saved when it was set here, else the zone
    property string systemZone: ""
    Process {
        id: zoneNow
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector { onStreamFinished: root.systemZone = text.trim() }
    }
    FileView {
        id: homeFile
        path: Quickshell.env("HOME") + "/.config/helium/home-city.json"
        printErrors: false
        JsonAdapter { id: saved; property string name: ""; property string zone: ""; property real lat: 0; property real lon: 0 }
    }
    readonly property var home: systemZone === "" ? (cities.find(c => c.home) ?? cities[0])
        : cities.find(c => c.zone === systemZone)
          ?? (saved.zone === systemZone ? { name: saved.name, zone: saved.zone, lat: saved.lat, lon: saved.lon }
          : { name: systemZone.split("/").pop().replace(/_/g, " "), zone: systemZone, lat: 0, lon: 0 })

    // a city picked on the globe, offered as the new system timezone
    property var picked: null           // { name, zone, lat, lon }
    property string tzError: ""
    Process {
        id: setTz
        property var city: null
        stderr: StdioCollector { id: setTzErr }
        onExited: code => {
            if (code !== 0) { root.tzError = setTzErr.text.trim() || "Not changed"; return }
            saved.name = city.name; saved.zone = city.zone; saved.lat = city.lat; saved.lon = city.lon
            homeFile.writeAdapter()
            root.systemZone = city.zone; root.picked = null; root.tzError = ""
            probe.running = true
            Quickshell.execDetached(["notify-send", "-a", "Clock", "-i", "preferences-system-time", "Timezone changed", city.name + " · " + city.zone])
            // the bar's clock keeps the old zone until Quickshell restarts
            Quickshell.execDetached(["sh", "-c", "sleep 1; pkill -f '^qs -c helium'; sleep 0.5; hyprctl dispatch 'hl.dsp.exec_cmd(\"qs -c helium -d\")'"])
        }
    }
    function makeHome(c) {
        if (setTz.running) return
        tzError = ""; setTz.city = c
        setTz.command = ["timedatectl", "set-timezone", c.zone]
        setTz.running = true
    }
    SystemClock { id: clockTick; precision: SystemClock.Minutes }
    Process {
        id: probe
        command: ["sh", "-c", "date +%z; " + root.cities.map(c => "TZ=" + c.zone + " date +%z").join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const parse = z => { const m = /([+-])(\d\d)(\d\d)/.exec(z || ""); if (!m) return null; const v = Number(m[2]) * 3600 + Number(m[3]) * 60; return m[1] === "-" ? -v : v }
                const lines = text.trim().split("\n")
                root.localOffset = parse(lines[0]) || 0
                const o = {}
                root.cities.forEach((c, i) => o[c.zone] = parse(lines[i + 1]))
                root.offsets = o
            }
        }
    }
    function offsetLabel(d) {
        if (d === 0) return "same time"
        const a = Math.abs(d), h = Math.floor(a / 3600), m = Math.floor((a % 3600) / 60)
        return (d > 0 ? "+" : "−") + h + "h" + (m ? String(m).padStart(2, "0") : "")
    }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: root.sp(6)
        Loader {   // the globe, centred on home
            active: root.visible
            Layout.fillWidth: true
            Layout.preferredHeight: root.sp(400)   // globe + its footer (selected city) + jump box
            source: "elsewhen/Globe.qml"
            onLoaded: {
                item.foreground = Qt.binding(() => Theme.text)
                item.fontFamily = Theme.fontFamily
                item.hour24 = Qt.binding(() => BarSettings.hour24)
                item.offsetMode = "home"
                item.homeOffsetMinutes = Qt.binding(() => Math.round(root.localOffset / 60))
                item.trackedNames = root.cities.map(c => c.name.toLowerCase())
                item.trackedCities = Qt.binding(() => root.cities.filter(c => c.zone !== root.home.zone).map(c => [c.name, c.zone, c.lat, c.lon, 1]))
                item.homeRow = Qt.binding(() => [root.home.name, root.home.zone, root.home.lat, root.home.lon, 0])
                item.citySelected.connect((label, zone) => {
                    const c = item.selected >= 0 ? item.allCities[item.selected] : null
                    root.picked = c ? { name: String(c[0]), zone: String(c[1]), lat: Number(c[2]), lon: Number(c[3]) } : { name: label, zone: zone, lat: 0, lon: 0 }
                })
                item.skyTint = true
                item.jumpOptions = Qt.binding(() => root.jumpOptions)
            }
        }
        Rectangle {   // make the picked city the system timezone
            visible: !!root.picked && root.picked.zone !== root.systemZone && root.systemZone !== ""
            Layout.fillWidth: true
            implicitHeight: root.sp(38)
            radius: root.sp(10)
            color: tzm.containsMouse ? Theme.alpha(Theme.accent, 0.28) : Theme.alpha(Theme.accent, 0.16)
            Text {
                anchors.centerIn: parent
                text: setTz.running ? "Changing timezone…" : root.picked ? "Make " + root.picked.name + " my timezone  (" + root.picked.zone + ")" : ""
                color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: root.sp(13); font.bold: true
            }
            MouseArea { id: tzm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.makeHome(root.picked) }
        }
        Text { visible: root.tzError !== ""; Layout.fillWidth: true; wrapMode: Text.WordWrap; text: root.tzError; color: Theme.bad; font.family: Theme.fontFamily; font.pixelSize: root.sp(11) }
        Column {   // the big home time
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: root.sp(4)
            spacing: root.sp(2)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: root.sp(8)
                Text {
                    id: bigTime
                    text: Qt.formatTime(clockTick.date, BarSettings.timeFormat()).split(" ")[0]
                    color: root.fg; font.family: Theme.fontFamily; font.pixelSize: root.sp(56); font.bold: true
                }
                Text {
                    visible: !BarSettings.hour24
                    anchors.baseline: bigTime.baseline
                    text: Qt.formatTime(clockTick.date, "h:mm AP").split(" ")[1]
                    color: Theme.accent; font.family: Theme.fontFamily; font.pixelSize: root.sp(20); font.bold: true
                }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.home.name + " · " + Qt.formatDate(clockTick.date, "dddd, MMMM d")
                color: Qt.darker(root.fg, 1.4); font.family: Theme.fontFamily; font.pixelSize: root.sp(13)
            }
        }
        Rectangle { Layout.fillWidth: true; Layout.topMargin: root.sp(6); implicitHeight: 1; color: root.fg; opacity: 0.1 }
        Repeater {
            model: root.cities.filter(c => c.zone !== root.home.zone)
            Item {
                id: city
                required property var modelData
                readonly property var off: root.offsets[modelData.zone]
                readonly property var t: off === undefined || off === null ? null : new Date(clockTick.date.getTime() + off * 1000)
                readonly property int hour: t ? t.getUTCHours() : 0
                readonly property bool day: hour >= 6 && hour < 18
                readonly property var here: new Date(clockTick.date.getTime() + root.localOffset * 1000)
                readonly property int dayDiff: t ? Math.round((Date.UTC(t.getUTCFullYear(), t.getUTCMonth(), t.getUTCDate()) - Date.UTC(here.getUTCFullYear(), here.getUTCMonth(), here.getUTCDate())) / 86400000) : 0
                Layout.fillWidth: true
                implicitHeight: root.sp(44)
                Rectangle { anchors.fill: parent; radius: root.sp(8); color: "transparent" }
                Glyph {
                    id: sky
                    anchors.left: parent.left; anchors.leftMargin: root.sp(8); anchors.verticalCenter: parent.verticalCenter
                    name: city.day ? "sun" : "moon"; size: 15 * root.s; color: city.day ? root.fg : Theme.dim
                }
                Column {
                    anchors.left: sky.right; anchors.leftMargin: root.sp(10); anchors.verticalCenter: parent.verticalCenter
                    Text { text: city.modelData.name; color: root.fg; font.family: Theme.fontFamily; font.pixelSize: root.sp(14); font.bold: true }
                    Text {
                        text: city.t ? (city.dayDiff > 0 ? "tomorrow · " : city.dayDiff < 0 ? "yesterday · " : "") + root.offsetLabel(city.off - root.localOffset) : "…"
                        color: Qt.darker(root.fg, 1.5); font.family: Theme.fontFamily; font.pixelSize: root.sp(11)
                    }
                }
                Text {
                    anchors.right: parent.right; anchors.rightMargin: root.sp(30); anchors.verticalCenter: parent.verticalCenter
                    text: city.t ? ((BarSettings.hour24 ? String(city.hour).padStart(2, "0") : (city.hour % 12 || 12)) + ":" + String(city.t.getUTCMinutes()).padStart(2, "0")) : ""
                    color: root.fg; font.family: Theme.fontFamily; font.pixelSize: root.sp(22); font.bold: true
                    Text {
                        anchors.left: parent.right; anchors.leftMargin: root.sp(4); anchors.baseline: parent.baseline
                        visible: !BarSettings.hour24
                        text: city.hour < 12 ? "AM" : "PM"; color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: root.sp(11); font.bold: true
                    }
                }
            }
        }
    }
}
