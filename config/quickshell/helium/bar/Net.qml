// Net: Tailscale + DNS + speed test in one round glyph (same family as Duo).
//   outer arc (240 deg): DNS - the provider's colour (faint = ISP default, orange-ish warn = unknown
//     servers, red = last change failed); flashes when it switches.
//   needle: last speed test download, 1 Mbps (left) .. 1 Gbps (right), red < 10, orange < 50 Mbps,
//     dim before any test; sweeps while a test runs; the glyph pulses + a notification when done.
//   three dots: Tailscale - lit = connected, dim = stopped, red = needs login, blink while switching.
// Click: NetPopup. Right click: run a speed test. Middle click: Tailscale on / off.
import QtQuick
import QtQuick.Shapes
import ".."

Pill {
    id: pill
    ipcName: "net"
    dropdown: popup

    Tailscale { id: ts; open: popup.visible || tsPopup.visible }
    Speedtest { id: st; onDone: pulse.restart() }
    Dns { id: dns }
    readonly property alias ts: ts
    readonly property alias st: st
    readonly property alias dns: dns

    readonly property color dnsColor: dns.error ? Theme.bad
        : dns.current === "custom" ? Theme.warn
        : dns.active && dns.active.color ? dns.active.color
        : Theme.alpha(Theme.text, 0.3)
    readonly property real speed: st.result ? Math.max(0, Math.min(1, Math.log10(Math.max(1, st.result.down)) / 3)) : 0
    readonly property color speedColor: st.running ? Theme.accent : !st.result ? Theme.dim
        : st.result.down < 10 ? Theme.bad : st.result.down < 50 ? Theme.warn : Theme.good

    // ---- glyph ----
    readonly property real d: Math.round(34 * s)
    readonly property real lw: Math.max(2, 3 * s)

    property real flash: 0     // DNS switched
    Connections { target: dns; function onCurrentChanged() { flashAnim.restart() } }
    NumberAnimation { id: flashAnim; target: pill; property: "flash"; from: 1; to: 0; duration: 700; easing.type: Easing.OutCubic }

    property real sweep: 0     // needle while testing
    SequentialAnimation on sweep {
        running: st.running
        loops: Animation.Infinite
        NumberAnimation { to: 1; duration: 900; easing.type: Easing.InOutSine }
        NumberAnimation { to: 0.1; duration: 900; easing.type: Easing.InOutSine }
    }

    property int blink: 0      // Tailscale switching: dots light in turn
    Timer { interval: 220; repeat: true; running: ts.switching; onTriggered: pill.blink = (pill.blink + 1) % 3 }

    Item {
        id: art
        width: pill.d
        height: pill.d
        anchors.verticalCenter: parent.verticalCenter
        SequentialAnimation on scale {
            id: pulse
            running: false
            NumberAnimation { to: 1.25; duration: 160; easing.type: Easing.OutQuad }
            NumberAnimation { to: 1; duration: 420; easing.type: Easing.OutBack }
        }

        Shape {   // DNS arc
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: pill.dnsColor
                Behavior on strokeColor { ColorAnimation { duration: 400 } }
                strokeWidth: pill.lw * (1 + 0.6 * pill.flash)
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: pill.d / 2; centerY: pill.d / 2; radiusX: (pill.d - pill.lw) / 2; radiusY: radiusX; startAngle: 150; sweepAngle: 240 }
            }
            opacity: dns.busy ? 0.5 : 1
        }

        Rectangle {   // speed needle, from the centre
            readonly property real len: pill.d * 0.3
            width: Math.max(1.6, pill.lw * 0.8)
            height: len
            radius: width / 2
            x: pill.d / 2 - width / 2
            y: pill.d / 2 - len
            transformOrigin: Item.Bottom
            rotation: -120 + 240 * (st.running ? pill.sweep : pill.speed)
            Behavior on rotation { enabled: !st.running; NumberAnimation { duration: 600; easing.type: Easing.OutBack } }
            color: pill.speedColor
        }
        Rectangle {   // hub
            width: Math.max(3, pill.d * 0.13); height: width; radius: width / 2
            x: pill.d / 2 - width / 2; y: pill.d / 2 - height / 2
            color: pill.speedColor
        }

        Row {   // Tailscale dots, in the arc's gap
            anchors.horizontalCenter: parent.horizontalCenter
            y: pill.d * 0.74
            spacing: Math.max(1.5, pill.d * 0.06)
            Repeater {
                model: 3
                Rectangle {
                    required property int index
                    width: Math.max(3, pill.d * 0.1); height: width; radius: width / 2
                    color: ts.needsLogin ? Theme.bad
                         : ts.switching ? (pill.blink === index ? Theme.text : Theme.alpha(Theme.text, 0.2))
                         : ts.up ? Theme.good : Theme.alpha(Theme.text, 0.2)
                    Behavior on color { ColorAnimation { duration: 150 } }
                }
            }
        }
    }

    onClicked: { ts.poll(); dns.detect(); popup.visible = !popup.visible }
    onRightClicked: st.run()
    onMiddleClicked: ts.flip()
    NetPopup { id: popup; anchorItem: pill; s: pill.s; net: pill }
    function openTailscale() { popup.visible = false; tsPopup.visible = true }
    TailscalePopup { id: tsPopup; anchorItem: pill; s: pill.s; ts: ts }
}
