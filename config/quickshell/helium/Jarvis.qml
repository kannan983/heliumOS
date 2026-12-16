// "Jarvis" orb: geodesic wire sphere inside segmented rings and a particle band,
// on a dark disc. Ported from an earlier orb (Orb.qml + orb.py): the
// Python QQuick3DGeometry classes became ProceduralMesh built in JS, and the
// voice states became speaker audio (quiet = idle look, sound = speaking look).
import QtQuick
import QtQuick.Shapes
import QtQuick3D
import QtQuick3D.Helpers

Item {
    id: orb

    // inputs from shell.qml
    property real level: 0          // bass 0..1
    property real wave: 0           // mid 0..1
    property real sparkle: 0        // treble 0..1
    property real lean: 0           // -1 left .. +1 right
    property bool active: false     // sound playing
    property bool running: true     // false = frozen (no redraws)
    property color wireColor: "#d9f7f5"
    property color ringColor: "#3894c7"
    property color dustColor: "#66ebdb"
    // status rings (shell.qml): sound bands for the particle ring, gauges for the segment rings
    property var bandsL: [0, 0, 0, 0, 0, 0, 0, 0]   // left speaker, low..high, 0..1
    property var bandsR: [0, 0, 0, 0, 0, 0, 0, 0]
    property real react: 0.18                         // how far a loud band pushes the particles out
    property bool gauges: true                        // segment rings = RAM (inner) / CPU (outer)
    property real ram: 0                              // 0..1
    property real cpu: 0                              // 0..1
    property int coreDetail: 2                        // core subdivisions: 2 = fine sphere, 0 = 20-facet spike ball
    property real coreBoost: 1                        // core spin multiplier (faster while agents work)
    property bool thinking: false                     // an agent is thinking/writing: rings whirl, glow pulses
    property real think: thinking ? 1 : 0
    Behavior on think { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
    Behavior on wireColor { ColorAnimation { duration: 700 } }
    Behavior on ringColor { ColorAnimation { duration: 700 } }
    Behavior on dustColor { ColorAnimation { duration: 700 } }
    function v4(a, i) { return Qt.vector4d(a[i], a[i + 1], a[i + 2], a[i + 3]) }

    // looks from the UIP orb: idle when quiet, speaking when sound plays
    readonly property var look: active
        ? { bright: 1.00, wave: 0.050, spin: 20, ring: 8, shell: 10, scale: 1.04 }
        : { bright: 0.55, wave: 0.020, spin: 10, ring: 4, shell: 5,  scale: 1.00 }
    property real baseBright: look.bright
    // thinking: a slow glow pulse on top of the look's brightness
    readonly property real bright: baseBright * (1 + 0.45 * think * (0.5 + 0.5 * Math.sin(t * 4.5)))
    property real baseWave: look.wave
    property real spin: look.spin
    property real ringSpeed: look.ring
    property real shellSpeed: look.shell
    property real orbScale: look.scale
    Behavior on baseBright { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
    Behavior on baseWave { NumberAnimation { duration: 700; easing.type: Easing.InOutQuad } }
    Behavior on spin { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
    Behavior on ringSpeed { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
    Behavior on shellSpeed { NumberAnimation { duration: 900; easing.type: Easing.InOutQuad } }
    Behavior on orbScale { NumberAnimation { duration: 700; easing.type: Easing.OutBack } }

    // the particle band was tuned for a ~1200 px orb: dim it on small sizes so 7000 points don't pile up
    readonly property real dust: Math.max(0.22, Math.min(1, width / 900))

    property real t: 0
    property real coreAngle: 0
    property real ringAngle: 0
    property real shellAngle: 0

    // 30 fps with sound, 15 fps quiet; stopped when frozen
    Timer {
        property real last: Date.now()
        interval: orb.active || orb.thinking ? 33 : 66
        running: orb.running
        repeat: true
        onRunningChanged: last = Date.now()
        onTriggered: {
            const now = Date.now()
            const dt = Math.min((now - last) / 1000, 0.1)
            last = now
            orb.t += dt
            orb.coreAngle += orb.spin * orb.coreBoost * dt
            orb.ringAngle += orb.ringSpeed * (1 + 2.5 * orb.think) * dt
            orb.shellAngle += orb.shellSpeed * dt
        }
    }

    // ---- geometry (was orb.py) ----
    function rgba(c, a) { return Qt.vector4d(c.r, c.g, c.b, a) }

    // seeded random so the rings and particles look the same every start
    function rng(seed) {
        let s = seed >>> 0
        return () => {
            s = (s + 0x6D2B79F5) >>> 0
            let t = s
            t = Math.imul(t ^ (t >>> 15), t | 1)
            t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
            return ((t ^ (t >>> 14)) >>> 0) / 4294967296
        }
    }
    function gauss(r, sd) { return Math.sqrt(-2 * Math.log(1 - r())) * Math.cos(2 * Math.PI * r()) * sd }

    function icoWire(color, detail) {
        const unit = v => { const n = Math.hypot(v[0], v[1], v[2]); return [v[0] / n, v[1] / n, v[2] / n] }
        const t = (1 + Math.sqrt(5)) / 2
        const verts = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t],
                       [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]].map(unit)
        let faces = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2],
                     [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5],
                     [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
        for (let s = 0; s < detail; s++) {
            const mids = {}
            const mid = (a, b) => {
                const key = Math.min(a, b) + "_" + Math.max(a, b)
                if (!(key in mids)) {
                    mids[key] = verts.length
                    verts.push(unit([(verts[a][0] + verts[b][0]) / 2, (verts[a][1] + verts[b][1]) / 2, (verts[a][2] + verts[b][2]) / 2]))
                }
                return mids[key]
            }
            const next = []
            for (const [a, b, c] of faces) {
                const ab = mid(a, b), bc = mid(b, c), ca = mid(c, a)
                next.push([a, ab, ca], [b, bc, ab], [c, ca, bc], [ab, bc, ca])
            }
            faces = next
        }
        const edges = {}
        for (const [a, b, c] of faces)
            for (const [x, y] of [[a, b], [b, c], [c, a]]) edges[Math.min(x, y) + "_" + Math.max(x, y)] = [x, y]
        const pos = [], col = []
        const c4 = rgba(color, 0.9)
        for (const k in edges) for (const i of edges[k]) {
            pos.push(Qt.vector3d(verts[i][0], verts[i][1], verts[i][2]))
            col.push(c4)
        }
        return { pos, col }
    }

    // full = gauge mode (no missing tiles). uv.x = place around the ring from the top,
    // clockwise 0..1 (what the gauge fills); uv.y = 0 inner ring, 1 outer ring
    function segmentRing(color, full) {
        const r = rng(7), pos = [], col = [], uv = []
        let ringId = 0
        for (const [r0, r1, n] of [[0.50, 0.58, 40], [0.61, 0.74, 56]]) {
            const step = 2 * Math.PI / n
            for (let k = 0; k < n; k++) {
                const skip = r() < 0.12
                if (skip && !full) continue
                const a0 = k * step, a1 = (k + 0.8) * step
                const c4 = rgba(color, 0.55 * (full ? 0.6 + 0.4 * r() : 0.2 + 0.8 * r()))
                const am = (a0 + a1) / 2
                const u = (((Math.PI / 2 - am) % (2 * Math.PI)) + 2 * Math.PI) % (2 * Math.PI) / (2 * Math.PI)
                const q = [[r0, a0], [r1, a0], [r1, a1], [r0, a1]].map(([rr, a]) => Qt.vector3d(rr * Math.cos(a), rr * Math.sin(a), 0))
                for (const i of [0, 1, 2, 0, 2, 3]) { pos.push(q[i]); col.push(c4); uv.push(Qt.vector2d(u, ringId)) }
            }
            ringId++
        }
        return { pos, col, uv }
    }

    function particleBand(seed, color) {
        const r = rng(seed + 11), pos = [], col = []
        for (let i = 0; i < 3500; i++) {
            const a = r() * 2 * Math.PI
            const dust = r() < 0.12
            const rad = 0.93 + 0.035 * Math.sin(3 * a + seed) + 0.02 * Math.sin(7 * a + 2 * seed) + gauss(r, dust ? 0.09 : 0.022)
            const alpha = 0.1 + r() * ((dust ? 0.5 : 0.9) - 0.1)
            pos.push(Qt.vector3d(rad * Math.cos(a), rad * Math.sin(a), gauss(r, 0.06)))
            col.push(rgba(color, alpha))
        }
        return { pos, col }
    }

    // ---- dark backplate + core glow ----
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: 1
            strokeColor: Qt.rgba(orb.dustColor.r, orb.dustColor.g, orb.dustColor.b, 0.06 + 0.12 * orb.bright)
            fillGradient: RadialGradient {
                centerX: orb.width / 2; centerY: orb.height / 2; centerRadius: orb.width * 0.46
                focalX: centerX; focalY: centerY
                GradientStop { position: 0.0; color: Qt.rgba(0.01, 0.08, 0.10, 0.80) }
                GradientStop { position: 0.85; color: Qt.rgba(0.01, 0.08, 0.10, 0.74) }
                GradientStop { position: 1.0; color: Qt.rgba(0.01, 0.08, 0.10, 0.40) }
            }
            PathAngleArc { centerX: orb.width / 2; centerY: orb.height / 2; radiusX: orb.width * 0.46; radiusY: orb.width * 0.46; sweepAngle: 360 }
        }
        ShapePath {
            strokeWidth: -1
            fillGradient: RadialGradient {
                centerX: orb.width / 2; centerY: orb.height / 2; centerRadius: orb.width * 0.2
                focalX: centerX; focalY: centerY
                GradientStop { position: 0.0; color: Qt.rgba(orb.dustColor.r, orb.dustColor.g, orb.dustColor.b, 0.22 * orb.bright * (1 + orb.level)) }
                GradientStop { position: 1.0; color: "transparent" }
            }
            PathAngleArc { centerX: orb.width / 2; centerY: orb.height / 2; radiusX: orb.width * 0.2; radiusY: orb.width * 0.2; sweepAngle: 360 }
        }
    }

    component Glow: CustomMaterial {
        property real uTime: orb.t
        property real uWave: 0
        property real uBright: orb.bright
        property real uBackFade: 0.3
        property real uPointSize: 1.0
        property vector3d uTint: Qt.vector3d(1, 1, 1)
        property real uReact: 0
        property vector4d uBandsL0: Qt.vector4d(0, 0, 0, 0)
        property vector4d uBandsL1: Qt.vector4d(0, 0, 0, 0)
        property vector4d uBandsR0: Qt.vector4d(0, 0, 0, 0)
        property vector4d uBandsR1: Qt.vector4d(0, 0, 0, 0)
        shadingMode: CustomMaterial.Unshaded
        sourceBlend: CustomMaterial.One
        destinationBlend: CustomMaterial.One
        cullMode: Material.NoCulling
        depthDrawMode: Material.NeverDepthDraw
        vertexShader: "shaders/glow.vert"
        fragmentShader: "shaders/glow.frag"
    }

    View3D {
        anchors.fill: parent
        environment: SceneEnvironment {
            backgroundMode: SceneEnvironment.Transparent
            antialiasingMode: SceneEnvironment.MSAA
            antialiasingQuality: SceneEnvironment.Medium   // High buys nothing at this size
        }

        // Scene is ~1 unit across; the default clipNear (10) would clip all of it.
        PerspectiveCamera { z: 3.8; fieldOfView: 38; clipNear: 0.1; clipFar: 100 }

        Node {
            readonly property real breath: orb.orbScale * (1 + 0.015 * Math.sin(orb.t * 1.2) + 0.06 * orb.level)
            scale: Qt.vector3d(breath, breath, breath)
            eulerRotation.x: -12
            eulerRotation.y: orb.lean * 18     // leans toward the louder speaker

            Model {
                geometry: ProceduralMesh {
                    readonly property var g: orb.icoWire(orb.wireColor, orb.coreDetail)
                    primitiveMode: ProceduralMesh.Lines
                    positions: g.pos
                    colors: g.col
                }
                scale: orb.coreDetail < 2 ? Qt.vector3d(0.44, 0.44, 0.44) : Qt.vector3d(0.4, 0.4, 0.4)
                eulerRotation: Qt.vector3d(20, orb.coreAngle, 8)
                materials: Glow { uBackFade: 0.15; uBright: orb.bright * (1 + 0.6 * orb.level) }
            }
            Model {
                geometry: ProceduralMesh {
                    readonly property var g: orb.segmentRing(orb.ringColor, orb.gauges)
                    primitiveMode: ProceduralMesh.Triangles
                    positions: g.pos
                    colors: g.col
                    uv0s: g.uv
                }
                eulerRotation.z: orb.gauges ? 0 : orb.ringAngle     // gauges hold still so they stay readable
                materials: CustomMaterial {
                    property real uBright: orb.bright
                    property real uInner: orb.ram
                    property real uOuter: orb.cpu
                    property real uGauges: orb.gauges ? 1 : 0
                    property color uHot: "#ff9f1c"
                    shadingMode: CustomMaterial.Unshaded
                    sourceBlend: CustomMaterial.One
                    destinationBlend: CustomMaterial.One
                    cullMode: Material.NoCulling
                    depthDrawMode: Material.NeverDepthDraw
                    vertexShader: "shaders/ring.vert"
                    fragmentShader: "shaders/ring.frag"
                }
            }
            Model {
                geometry: ProceduralMesh {
                    readonly property var g: orb.particleBand(1, orb.dustColor)
                    primitiveMode: ProceduralMesh.Points
                    positions: g.pos
                    colors: g.col
                }
                eulerRotation.z: orb.shellAngle
                materials: Glow {
                    uWave: orb.baseWave * (1 + 1.2 * orb.level) + orb.wave * 0.015
                    uPointSize: (1.3 + 0.8 * orb.sparkle) * Screen.devicePixelRatio
                    uBright: orb.bright * orb.dust * (1 + 0.6 * orb.sparkle)
                    uReact: orb.react
                    uBandsL0: orb.v4(orb.bandsL, 0); uBandsL1: orb.v4(orb.bandsL, 4)
                    uBandsR0: orb.v4(orb.bandsR, 0); uBandsR1: orb.v4(orb.bandsR, 4)
                }
            }
            Model {
                geometry: ProceduralMesh {
                    readonly property var g: orb.particleBand(2, orb.dustColor)
                    primitiveMode: ProceduralMesh.Points
                    positions: g.pos
                    colors: g.col
                }
                scale: Qt.vector3d(1.03, 1.03, 1.03)
                eulerRotation: Qt.vector3d(10, 0, -0.7 * orb.shellAngle)
                materials: Glow {
                    uWave: orb.baseWave * (1.3 + 1.2 * orb.level) + orb.wave * 0.015
                    uPointSize: 1.1 * Screen.devicePixelRatio
                    uBright: orb.bright * orb.dust * 0.7
                    uReact: orb.react * 0.8
                    uBandsL0: orb.v4(orb.bandsL, 0); uBandsL1: orb.v4(orb.bandsL, 4)
                    uBandsR0: orb.v4(orb.bandsR, 0); uBandsR1: orb.v4(orb.bandsR, 4)
                }
            }
        }
    }
}
