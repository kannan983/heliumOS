// Agents icon (Claude Code / Codex), a small cousin of the orb.
//   rings:   inner = 5-hour limit (from the bottom), outer = weekly limit (from the top), clockwise, in the
//            band color (green <= 33%, orange <= 66%, red above)
//   centre:   a tiny Jarvis wire orb (spins slowly idle, faster thinking, fast writing)
//   idle:     it breathes softly (white <-> band color)
//   thinking: a short comet circles the outer ring
//   writing:  three particles orbit fast
//   blocked:  amber pulse (waiting for your answer / permission)
//   > 85%:    red heartbeat while idle
//   finished: a ring bursts outward (with the clock's "Agent finished" + chime)
// One timer drives everything: 8 fps idle, 15-20 fps only while working, and only on the
// focused monitor's bar. Click: agents drop-down.
import QtQuick
import QtQuick.Shapes
import Quickshell.Hyprland
import ".."

Pill {
    id: pill
    visible: Agents.peak >= 0
    implicitWidth: implicitHeight + Math.round(10 * s)

    function bandColor(p) { return p <= 0.33 ? Theme.good : p <= 0.66 ? Theme.warn : Theme.bad }
    readonly property string phase: Agents.phase
    readonly property bool heartbeat: phase === "idle" && Agents.peak > 0.85
    readonly property color band: bandColor(Agents.peak)

    // only the bar on the monitor you're using animates; the other one shows the rings and the
    // orb standing still (halves the cost while an agent works). No focus info yet = animate.
    readonly property bool here: !Hyprland.focusedMonitor || !screen || Hyprland.focusedMonitor.name === screen.name

    // animation clock (seconds)
    property real t: 0
    Timer {
        // ~20 fps writing, ~15 fps thinking, ~12 fps pulses, 8 fps idle (it runs on every monitor's bar)
        interval: pill.phase === "writing" ? 50 : pill.phase === "thinking" ? 66 : pill.heartbeat || pill.phase === "blocked" ? 83 : 125
        repeat: true
        running: pill.visible && pill.here
        onTriggered: pill.t += interval / 1000
    }

    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1) }
    // 0..1 envelopes
    readonly property real breath: (1 - Math.cos(t * 2 * Math.PI / 3.2)) / 2
    readonly property real pulse: (1 - Math.cos(t * 2 * Math.PI / 1.1)) / 2
    readonly property real beat: {                       // two beats, then a rest (1.4 s cycle)
        const x = t % 1.4
        return Math.max(Math.exp(-Math.pow((x - 0.12) / 0.06, 2)), 0.7 * Math.exp(-Math.pow((x - 0.38) / 0.07, 2)))
    }
    readonly property color iconColor: phase === "blocked" ? mix(Theme.text, Theme.warn, pulse)
                                      : heartbeat ? mix(Theme.text, Theme.bad, beat)
                                      : phase === "idle" ? mix(Theme.text, band, breath * 0.8)
                                      : Theme.text

    Item {
        id: art
        readonly property real d: Math.round(30 * pill.s)
        width: d
        height: d
        readonly property real c: d / 2
        readonly property real stroke: Math.max(1.2, 1.6 * pill.s)
        readonly property real rIn: 10.5 * pill.s
        readonly property real rOut: 13.6 * pill.s

        component Ring: Shape {
            id: ring
            property real radius
            property real value          // 0..1, -1 = none
            property color color
            property real start: -90     // -90 = top, 90 = bottom
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {   // track
                strokeWidth: art.stroke; strokeColor: Theme.alpha(Theme.text, 0.12); fillColor: "transparent"
                PathAngleArc { centerX: art.c; centerY: art.c; radiusX: ring.radius; radiusY: ring.radius; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {   // fill, clockwise from `start`
                strokeWidth: art.stroke; strokeColor: ring.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: art.c; centerY: art.c; radiusX: ring.radius; radiusY: ring.radius; startAngle: ring.start; sweepAngle: 360 * Math.max(0, ring.value) }
            }
        }
        Ring { radius: art.rIn; value: Agents.session; color: pill.bandColor(Agents.session); start: 90 }
        Ring { radius: art.rOut; value: Agents.weekly; color: pill.bandColor(Agents.weekly) }

        // thinking: a comet circling the outer ring
        Shape {
            anchors.fill: parent
            visible: pill.phase === "thinking"
            preferredRendererType: Shape.CurveRenderer
            rotation: (pill.t * 160) % 360
            ShapePath {
                strokeWidth: art.stroke + 0.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                strokeColor: Theme.alpha(Theme.text, 0.9)
                PathAngleArc { centerX: art.c; centerY: art.c; radiusX: art.rOut; radiusY: art.rOut; startAngle: -90; sweepAngle: 55 }
            }
        }

        // writing: three particles orbiting
        Repeater {
            model: pill.phase === "writing" ? 3 : 0
            Rectangle {
                required property int index
                readonly property real a: pill.t * 2 * Math.PI / 1.1 + index * 2 * Math.PI / 3
                width: Math.max(2.5, 3.2 * pill.s); height: width; radius: width / 2
                x: art.c + (art.rOut + 0.5) * Math.cos(a) - width / 2
                y: art.c + (art.rOut + 0.5) * Math.sin(a) - height / 2
                color: Theme.text
                opacity: 0.6 + 0.4 * Math.sin(pill.t * 6 + index)
            }
        }

        // centre: a tiny Jarvis wire orb, spinning faster while the agent works
        MiniJarvis {
            anchors.centerIn: parent
            width: Math.round(16 * pill.s); height: width
            color: pill.iconColor
            spin: pill.t * (pill.phase === "writing" ? 140 : pill.phase === "thinking" ? 70 : 18)
        }

        // finished: a ring bursts outward
        Rectangle {
            id: burst
            anchors.centerIn: parent
            width: art.rOut * 2; height: width; radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: pill.band
            opacity: 0
        }
        ParallelAnimation {
            id: burstAnim
            NumberAnimation { target: burst; property: "scale"; from: 0.7; to: 1.5; duration: 900; easing.type: Easing.OutCubic }
            NumberAnimation { target: burst; property: "opacity"; from: 0.9; to: 0; duration: 900; easing.type: Easing.OutQuad }
        }
        Connections { target: Agents; function onFinished() { burstAnim.restart() } }
    }

    // helium-qs bar toggle agents   (opens it on the focused monitor)
    Connections {
        target: BarIpc
        function onToggled(name) {
            if (name === "agents" && pill.screen && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === pill.screen.name)
                popup.visible = !popup.visible
        }
    }
    onClicked: popup.visible = !popup.visible
    AgentsPopup { id: popup; anchorItem: pill; s: pill.s }
}
