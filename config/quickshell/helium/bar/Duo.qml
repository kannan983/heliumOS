// Duo: battery + network + volume in one round glyph (idea from github.com/Mikeli7666/DuoBar,
// MIT; redrawn here in QML).
//   outer arc (240 deg, gap at the bottom): battery level - white, orange < 30%, red < 15%,
//     green while plugged in/charging (+ small bolt). Plugged in and CPU or RAM stays above
//     60%: that load instead (orange, red above 85%). No battery: faint full ring.
//   centre: Wi-Fi strength / Ethernet / offline; 2 s headphones when the output becomes them.
//   four dots: volume (red when muted).
// Click: DuoPopup. Right click: mute. Scroll: volume.
import QtQuick
import QtQuick.Shapes
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import ".."

Pill {
    id: pill
    ipcName: "duo"
    dropdown: popup

    // ---- data ----
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var nets: wifi ? wifi.networks.values : []
    readonly property var net: wifi ? wifi.networks.values.find(n => n.connected) ?? null : null
    readonly property bool wired: Networking.devices.values.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property real signal: net ? net.signalStrength : 0

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real vol: sink && sink.audio ? sink.audio.volume : 0
    readonly property bool muted: !!(sink && sink.audio && sink.audio.muted)
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    readonly property var dev: UPower.displayDevice
    readonly property bool hasBattery: !!dev && dev.isPresent
    readonly property real pct: dev ? (dev.percentage > 1 ? dev.percentage / 100 : dev.percentage) : 0
    readonly property bool charging: !!dev && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.PendingCharge)
    readonly property bool plugged: !hasBattery || charging || dev.state === UPowerDeviceState.FullyCharged || !UPower.onBattery

    // plugged in: the busier of CPU / RAM, CPU smoothed over ~10 s so a short spike doesn't light it
    property real cpuAvg: 0
    Connections { target: SysStats; function onCpuChanged() { if (isFinite(SysStats.cpu)) pill.cpuAvg = isFinite(pill.cpuAvg) ? pill.cpuAvg + (SysStats.cpu - pill.cpuAvg) * 0.2 : SysStats.cpu } }
    readonly property real load: Math.max(cpuAvg, SysStats.ram)
    readonly property bool loadShown: plugged && load > 0.6

    readonly property real ringValue: loadShown ? load : hasBattery ? pct : 1
    readonly property color ringColor: loadShown ? (load > 0.85 ? Theme.bad : Theme.warn)
                                     : !hasBattery ? Theme.alpha(Theme.text, 0.35)
                                     : plugged ? Theme.good : pct < 0.15 ? Theme.bad : pct < 0.3 ? Theme.warn : Theme.text

    // headphones: brief centre icon when the output switches to them
    property bool phones: false
    onSinkChanged: if (sink && /headphone|headset|bluez|airpod|buds/i.test((sink.name || "") + " " + (sink.description || ""))) { phones = true; phonesTimer.restart() }
    Timer { id: phonesTimer; interval: 2000; onTriggered: pill.phones = false }

    readonly property string centreIcon: phones ? "headphones"
        : net ? (signal > 0.66 ? "wifi" : signal > 0.33 ? "wifi-2" : "wifi-1")
        : wired ? "network" : "wifi-off"

    // ---- glyph ----
    readonly property real d: Math.round(34 * s)        // diameter
    readonly property real lw: Math.max(2, 3 * s)       // ring stroke

    Item {
        width: pill.d
        height: pill.d
        anchors.verticalCenter: parent.verticalCenter

        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // track
                strokeColor: Theme.alpha(Theme.text, 0.14)
                strokeWidth: pill.lw
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: pill.d / 2; centerY: pill.d / 2; radiusX: (pill.d - pill.lw) / 2; radiusY: radiusX; startAngle: 150; sweepAngle: 240 }
            }
            ShapePath {   // value
                strokeColor: pill.ringColor
                strokeWidth: pill.lw
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: pill.d / 2; centerY: pill.d / 2; radiusX: (pill.d - pill.lw) / 2; radiusY: radiusX
                    startAngle: 150
                    sweepAngle: Math.max(1, 240 * Math.min(1, pill.ringValue))
                    Behavior on sweepAngle { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                }
            }
        }

        Glyph {   // Ethernet / headphones
            visible: pill.phones || (!pill.net && pill.wired)
            anchors.centerIn: parent
            anchors.verticalCenterOffset: -pill.d * 0.06
            name: pill.centreIcon
            size: pill.d * 0.5
            color: Theme.text
        }
        Shape {   // Wi-Fi: three rounded arcs + dot, unlit arcs dim (offline: all dim)
            id: wifiMark
            visible: !pill.phones && (pill.net || !pill.wired)
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            readonly property int bars: !pill.net ? 0 : pill.signal > 0.66 ? 3 : pill.signal > 0.33 ? 2 : 1
            readonly property real cx: pill.d / 2
            readonly property real cy: pill.d * 0.6
            readonly property real w: Math.max(1.6, pill.lw * 0.85)
            component Wave: ShapePath {
                property int n
                property real r
                strokeColor: wifiMark.bars >= n ? Theme.text : Theme.alpha(Theme.text, 0.25)
                strokeWidth: wifiMark.w
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: wifiMark.cx; centerY: wifiMark.cy; radiusX: r; radiusY: r; startAngle: 225; sweepAngle: 90 }
            }
            Wave { n: 1; r: pill.d * 0.11 }
            Wave { n: 2; r: pill.d * 0.21 }
            Wave { n: 3; r: pill.d * 0.31 }
        }
        Rectangle {   // the dot under the arcs
            visible: wifiMark.visible
            width: wifiMark.w * 1.5; height: width; radius: width / 2
            x: wifiMark.cx - width / 2; y: wifiMark.cy - height / 2
            color: pill.net ? Theme.text : Theme.alpha(Theme.text, 0.25)
        }

        Row {   // volume dots, in the ring's gap
            anchors.horizontalCenter: parent.horizontalCenter
            y: pill.d * 0.74
            spacing: Math.max(1.5, pill.d * 0.06)
            Repeater {
                model: 4
                Rectangle {
                    required property int index
                    readonly property bool lit: !pill.muted && pill.vol > index * 0.25 + 0.001
                    width: Math.max(3, pill.d * 0.09); height: width; radius: width / 2
                    color: pill.muted ? Theme.alpha(Theme.bad, 0.8) : lit ? Theme.text : Theme.alpha(Theme.text, 0.2)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }
        }

        Glyph {   // plugged in: small bolt top-right
            visible: pill.plugged && pill.hasBattery
            anchors { right: parent.right; top: parent.top; rightMargin: -pill.d * 0.06; topMargin: -pill.d * 0.06 }
            name: "bolt"
            size: pill.d * 0.3
            color: pill.charging ? Theme.good : Theme.dim
        }
    }

    onClicked: popup.visible = !popup.visible
    onRightClicked: if (sink && sink.audio) sink.audio.muted = !sink.audio.muted
    onScrolled: step => Cmd.noctalia(step > 0 ? "volume-up" : "volume-down")
    DuoPopup { id: popup; anchorItem: pill; s: pill.s; duo: pill }
    // the full Wi-Fi list and battery details (were the old Wi-Fi / Battery icons' drop-downs)
    function openWifi() { popup.visible = false; wifiPopup.visible = true }
    function openBattery() { popup.visible = false; batPopup.visible = true }
    WifiPopup { id: wifiPopup; anchorItem: pill; s: pill.s; w: pill }
    BatteryPopup { id: batPopup; anchorItem: pill; s: pill.s; bat: pill }
}
