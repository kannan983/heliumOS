// The Geodesic orb's wire ball as Qt Quick Shapes (drawn by the GPU), not a Canvas: the
// 2D Canvas was rasterized on the CPU every frame (17% of a core at 20 fps). Same look as
// bar/MiniJarvis: icosahedron (detail 0, 30 edges), far side dim, softly lit disc.
import QtQuick
import QtQuick.Shapes

Item {
    id: g
    property real spin: 0          // degrees around the vertical axis
    property real tilt: 18         // degrees toward the viewer
    property color color: "white"
    property real lineWidth: 2
    readonly property real r: Math.min(width, height) / 2 - lineWidth

    readonly property var mesh: {
        const unit = v => { const n = Math.hypot(v[0], v[1], v[2]); return [v[0] / n, v[1] / n, v[2] / n] }
        const t = (1 + Math.sqrt(5)) / 2
        const verts = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t],
                       [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(unit)
        const faces = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
                       [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
                       [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        const e = {}
        for (const [a, b, c] of faces) for (const [x, y] of [[a, b], [b, c], [c, a]]) e[Math.min(x, y) + "_" + Math.max(x, y)] = [x, y]
        return { verts, edges: Object.values(e) }
    }
    // [back segments, front segments] for the current spin
    readonly property var segs: {
        const cx = width / 2, cy = height / 2
        const a = spin * Math.PI / 180, b = tilt * Math.PI / 180
        const ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b)
        const p = mesh.verts.map(v => {
            const x = v[0] * ca + v[2] * sa, z = -v[0] * sa + v[2] * ca
            const y = v[1] * cb - z * sb, z2 = v[1] * sb + z * cb
            return [Qt.point(cx + x * r, cy - y * r), z2]
        })
        const back = [], front = []
        for (const [i, j] of mesh.edges) ((p[i][1] + p[j][1]) < 0 ? back : front).push([p[i][0], p[j][0]])
        return [back, front]
    }

    Rectangle {   // softly lit body
        anchors.centerIn: parent
        width: g.r * 2; height: width; radius: width / 2
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(g.color.r, g.color.g, g.color.b, 0.26) }
            GradientStop { position: 0.75; color: Qt.rgba(g.color.r, g.color.g, g.color.b, 0.07) }
            GradientStop { position: 1; color: Qt.rgba(g.color.r, g.color.g, g.color.b, 0.18) }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: g.lineWidth; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeColor: Qt.rgba(g.color.r, g.color.g, g.color.b, 0.28)
            PathMultiline { paths: g.segs[0] }
        }
        ShapePath {
            strokeWidth: g.lineWidth; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            strokeColor: Qt.rgba(g.color.r, g.color.g, g.color.b, 0.95)
            PathMultiline { paths: g.segs[1] }
        }
    }
}
