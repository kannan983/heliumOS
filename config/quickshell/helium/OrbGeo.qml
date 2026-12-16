// Orb style "Geodesic": the bar's agent icon at orb size. The MiniJarvis wire sphere spins with
// the agent (slow idle, faster thinking, fast writing); usage rings (inner 5-hour, outer weekly,
// green/orange/red; inner fills from the bottom, outer from the top); a comet circles while thinking, three particles while writing, an amber
// pulse when it needs you. Sound makes it swell. Agent state comes from herdr (Agents.qml).
import QtQuick
import QtQuick.Shapes

Item {
    id: g
    property real level: 0               // bass 0..1
    property bool active: false          // sound playing
    property bool running: true          // false = frozen, zero redraws
    property color wireColor: "white"
    property color ringColor: "#3894c7"
    readonly property string phase: Agents.phase
    readonly property real c: Math.min(width, height) / 2
    readonly property real stroke: Math.max(2, c * 0.03)
    readonly property real rIn: c * 0.80
    readonly property real rOut: c * 0.92
    property real t: 0
    function band(v) { return v <= 0.33 ? "#4eba65" : v <= 0.66 ? "#ff9f1c" : "#ff5555" }

    // 20 fps writing or with sound, 15 thinking, 8 idle (the caller stops it when quiet + idle)
    Timer {
        interval: g.phase === "writing" || g.active ? 50 : g.phase === "thinking" || g.phase === "blocked" ? 66 : 125
        repeat: true
        running: g.running
        onTriggered: g.t += interval / 1000
    }

    Rectangle {   // soft halo, pulses amber when blocked
        anchors.centerIn: parent
        width: g.rOut * 2.1; height: width; radius: width / 2
        color: "transparent"
        border.width: g.stroke * 3
        border.color: g.phase === "blocked" ? Qt.rgba(1, 0.62, 0.11, 0.25 + 0.25 * Math.sin(g.t * 6))
                                            : Qt.rgba(g.ringColor.r, g.ringColor.g, g.ringColor.b, 0.10 + g.level * 0.25)
    }

    component Ring: Shape {
        id: ring
        property real radius
        property real value          // 0..1, -1 = none
        property color color
        property real start: -90     // -90 = top, 90 = bottom
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: g.stroke; strokeColor: Qt.rgba(1, 1, 1, 0.10); fillColor: "transparent"
            PathAngleArc { centerX: g.c; centerY: g.c; radiusX: ring.radius; radiusY: ring.radius; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeWidth: g.stroke; strokeColor: ring.color; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: g.c; centerY: g.c; radiusX: ring.radius; radiusY: ring.radius; startAngle: ring.start; sweepAngle: 360 * Math.max(0, ring.value) }
        }
    }
    Ring { radius: g.rIn; value: Agents.session; color: g.band(Agents.session); start: 90 }
    Ring { radius: g.rOut; value: Agents.weekly; color: g.band(Agents.weekly) }

    Shape {   // thinking: a comet on the outer ring
        anchors.fill: parent
        visible: g.phase === "thinking"
        preferredRendererType: Shape.CurveRenderer
        rotation: (g.t * 160) % 360
        ShapePath {
            strokeWidth: g.stroke * 1.6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeColor: Qt.rgba(1, 1, 1, 0.9)
            PathAngleArc { centerX: g.c; centerY: g.c; radiusX: g.rOut; radiusY: g.rOut; startAngle: -90; sweepAngle: 55 }
        }
    }
    Repeater {   // writing: three particles orbiting
        model: g.phase === "writing" ? 3 : 0
        Rectangle {
            required property int index
            readonly property real a: g.t * 2 * Math.PI / 1.1 + index * 2 * Math.PI / 3
            width: g.stroke * 2.4; height: width; radius: width / 2
            x: g.c + g.rOut * Math.cos(a) - width / 2
            y: g.c + g.rOut * Math.sin(a) - height / 2
            color: "white"
            opacity: 0.6 + 0.4 * Math.sin(g.t * 6 + index)
        }
    }

    GeoSphere {   // the wire sphere (GPU shapes)
        anchors.centerIn: parent
        width: g.rIn * 1.45; height: width
        color: g.wireColor
        lineWidth: Math.max(1.5, g.c * 0.026)
        spin: g.t * (g.phase === "writing" ? 140 : g.phase === "thinking" ? 70 : 18) + g.level * 40
        scale: 1 + g.level * 0.12
        Behavior on scale { NumberAnimation { duration: 90 } }
    }
}
