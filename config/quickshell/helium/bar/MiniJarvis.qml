// A tiny Jarvis orb: the geodesic wire sphere from the big orb, rotated and drawn with plain
// 2D lines over a softly lit disc; the far side is dimmed so it reads as 3D.
// detail 0 = icosahedron (30 edges, legible at bar size), 1 = 120 edges (larger sizes).
// Repaints only when `spin` or `color` change (the caller's timer sets the pace).
import QtQuick

Canvas {
    id: c
    property real spin: 0          // degrees around the vertical axis
    property real tilt: 18         // degrees toward the viewer
    property color color: "white"
    property int detail: 0
    property real lineWidth: 0     // 0 = auto (thick enough to read at bar size)
    property var mesh: null
    onSpinChanged: requestPaint()
    onColorChanged: requestPaint()
    renderStrategy: Canvas.Cooperative

    function build() {
        const unit = v => { const n = Math.hypot(v[0], v[1], v[2]); return [v[0] / n, v[1] / n, v[2] / n] }
        const t = (1 + Math.sqrt(5)) / 2
        const verts = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t],
                       [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(unit)
        let faces = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
                     [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
                     [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        if (detail === 0) {
            const e0 = {}
            for (const [a, b, cc] of faces) for (const [x, y] of [[a, b], [b, cc], [cc, a]]) e0[Math.min(x, y) + "_" + Math.max(x, y)] = [x, y]
            mesh = { verts, edges: Object.values(e0) }
            return
        }
        const mids = {}
        const mid = (a, b) => {
            const k = Math.min(a, b) + "_" + Math.max(a, b)
            if (!(k in mids)) { mids[k] = verts.length; verts.push(unit(verts[a].map((x, i) => (x + verts[b][i]) / 2))) }
            return mids[k]
        }
        const next = []
        for (const [a, b, cc] of faces) { const ab = mid(a, b), bc = mid(b, cc), ca = mid(cc, a); next.push([a, ab, ca], [b, bc, ab], [cc, ca, bc], [ab, bc, ca]) }
        const edges = {}
        for (const [a, b, cc] of next) for (const [x, y] of [[a, b], [b, cc], [cc, a]]) edges[Math.min(x, y) + "_" + Math.max(x, y)] = [x, y]
        mesh = { verts, edges: Object.values(edges) }
    }
    Component.onCompleted: build()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        if (!mesh) return
        const r = Math.min(width, height) / 2 - 0.75, cx = width / 2, cy = height / 2
        const a = spin * Math.PI / 180, b = tilt * Math.PI / 180
        const ca = Math.cos(a), sa = Math.sin(a), cb = Math.cos(b), sb = Math.sin(b)
        const p = mesh.verts.map(v => {
            const x = v[0] * ca + v[2] * sa, z = -v[0] * sa + v[2] * ca      // spin (y axis)
            const y = v[1] * cb - z * sb, z2 = v[1] * sb + z * cb            // tilt (x axis)
            return [cx + x * r, cy - y * r, z2]
        })
        // softly lit body: brighter toward the upper left, a faint rim in the orb's color
        const g = ctx.createRadialGradient(cx - r * 0.35, cy - r * 0.35, r * 0.1, cx, cy, r)
        g.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.30))
        g.addColorStop(0.7, Qt.rgba(color.r, color.g, color.b, 0.08))
        g.addColorStop(1, Qt.rgba(color.r, color.g, color.b, 0.22))
        ctx.fillStyle = g
        ctx.beginPath(); ctx.arc(cx, cy, r, 0, 2 * Math.PI); ctx.fill()
        ctx.lineWidth = lineWidth > 0 ? lineWidth : Math.max(0.9, r / (detail === 0 ? 6 : 9))
        for (const back of [true, false]) {          // far side first, dim; near side on top
            ctx.strokeStyle = Qt.rgba(color.r, color.g, color.b, back ? 0.28 : 0.95)
            ctx.beginPath()
            for (const [i, j] of mesh.edges) {
                if (((p[i][2] + p[j][2]) < 0) !== back) continue
                ctx.moveTo(p[i][0], p[i][1]); ctx.lineTo(p[j][0], p[j][1])
            }
            ctx.stroke()
        }
    }
}
