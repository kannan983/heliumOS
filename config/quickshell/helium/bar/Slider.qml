// Horizontal slider 0..max (default 1) (drag, click or scroll). moved(v) fires live while dragging.
import QtQuick
import ".."

Item {
    id: slider
    property real value: 0
    property real max: 1
    property real s: 1
    property color fill: Theme.accent
    signal moved(real v)
    implicitHeight: Math.round(22 * s)
    implicitWidth: Math.round(200 * s)
    readonly property real v: Math.max(0, Math.min(1, value / max))
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: Math.round(6 * slider.s); radius: height / 2; color: Theme.alpha(Theme.text, 0.15) }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width * slider.v; height: Math.round(6 * slider.s); radius: height / 2; color: slider.fill }
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        x: (parent.width - width) * slider.v
        width: Math.round(16 * slider.s); height: width; radius: width / 2
        color: Theme.text
        scale: m.pressed ? 1.15 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: m
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function set(x) { slider.moved(slider.max * Math.max(0, Math.min(1, x / width))) }
        onPressed: e => set(e.x)
        onPositionChanged: e => { if (pressed) set(e.x) }
        onWheel: w => slider.moved(Math.max(0, Math.min(slider.max, slider.value + (w.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
