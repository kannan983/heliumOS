// Audio orb (Quickshell, runs next to Noctalia) that reacts to the speaker
// output (cava). Styles: Jarvis (3D, Jarvis.qml), Jarvis
// Geodesic (same, 20-facet core that spins with the agents) and Geodesic (OrbGeo.qml, the bar's
// agent icon at orb size). Click-through, except while Ctrl is held:
//   Ctrl + drag        move it (also to the other monitor)
//   Ctrl + right click settings (size, style, colors, reactions)
// Hyprland writes "1"/"0" to $XDG_RUNTIME_DIR/helium-orb-edit on Ctrl press/release.
// Start: qs -c helium    Settings are saved in orb.json next to this file.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

Scope {
    id: root

    readonly property string dir: Quickshell.shellDir
    readonly property var sizes: [180, 260, 340, 440]
    readonly property var styles: ["Jarvis", "Jarvis Geodesic", "Geodesic"]   // 0-1 Jarvis.qml (fine core / 20-facet core), 2 OrbGeo.qml
    // [main, second, particles]
    readonly property var palettes: ({
        "Jarvis": ["#d9f7f5", "#3894c7", "#66ebdb"],
        "White-Orange": ["#ffffff", "#ff9f1c", "#ffc46b"],
        "Green": ["#8fd9a0", "#4eba65", "#8fd9a0"],
        "Ice": ["#ffffff", "#5ad1ff", "#a8e8ff"],
        "Theme": [themeColors.primary, themeColors.secondary, themeColors.primary]
    })

    // ---- settings (orb.json) ----
    FileView {
        id: settingsFile
        path: root.dir + "/orb.json"
        blockLoading: true
        onAdapterUpdated: saveTimer.restart()   // save once things settle, not on every drag step
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: cfg
            property string screenName: ""
            property int x: 200
            property int y: 200
            property int sizeIndex: 1
            property int style: 0
            property string palette: "Jarvis"
            property bool lean: true
            property bool sparkle: true
            property bool breathe: true      // slow breathing when silent (false = freeze, zero redraws)
            property bool onTop: true        // false = behind windows
            property bool status: true       // core = agent limit, inner ring = RAM, outer ring = CPU
            property real gain: 4.0          // sensitivity 1..9
        }
    }

    Timer { id: saveTimer; interval: 500; onTriggered: settingsFile.writeAdapter() }

    // ---- theme colors from the Noctalia template ----
    QtObject {
        id: themeColors
        property string primary: "#7a73d6"
        property string secondary: "#ff9f1c"
    }
    FileView {
        path: Quickshell.env("HOME") + "/.cache/noctalia/orb-colors.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text())
                themeColors.primary = c.primary
                themeColors.secondary = c.secondary
            } catch (e) {}
        }
    }

    // ---- audio (cava) ----
    property real bass: 0
    property real mid: 0
    property real treble: 0
    property real leanValue: 0
    property var bandsL: [0, 0, 0, 0, 0, 0, 0, 0]   // per band 0..1, low..high
    property var bandsR: [0, 0, 0, 0, 0, 0, 0, 0]
    property bool active: false        // sound playing
    property real lastSound: 0

    Process {
        command: ["cava", "-p", root.dir + "/cava.conf"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                const v = line.split(";").filter(s => s !== "").map(Number)
                if (v.length < 16) return
                const g = cfg.gain * 0.5 / 100     // sensitivity 4 = twice cava's level
                const avg = (a, b, c) => (a + b + c) / 3
                // left 0..7 lowest first, right 15..8 lowest first
                const lb = avg(v[0], v[1], v[2]) * g, rb = avg(v[15], v[14], v[13]) * g
                const lm = avg(v[3], v[4], v[5]) * g, rm = avg(v[12], v[11], v[10]) * g
                const lt = (v[6] + v[7]) / 2 * g, rt = (v[9] + v[8]) / 2 * g
                const ease = (cur, target) => target > cur ? cur + (target - cur) * 0.6 : cur + (target - cur) * 0.15
                const bl = [], br = []
                for (let i = 0; i < 8; i++) {
                    bl.push(ease(root.bandsL[i], Math.min(1, v[i] * g)))
                    br.push(ease(root.bandsR[i], Math.min(1, v[15 - i] * g)))
                }
                root.bandsL = bl
                root.bandsR = br
                root.bass = ease(root.bass, Math.min(1, (lb + rb) / 2))
                root.mid = ease(root.mid, Math.min(1, (lm + rm) / 2))
                root.treble = ease(root.treble, Math.min(1, (lt + rt) / 2))
                const l = lb + lm + lt, r = rb + rm + rt
                root.leanValue = cfg.lean ? ease(root.leanValue, (r - l) / Math.max(0.05, l + r)) : 0
                if (l + r > 0.02) {
                    root.lastSound = Date.now()
                    root.active = true
                }
            }
        }
    }

    // ---- the orb window ----
    PanelWindow {
        id: win

        property bool dragging: false
        property bool menuOpen: false
        property real pressX: 0
        property real pressY: 0
        readonly property int orbSize: root.sizes[cfg.sizeIndex]
        readonly property bool interactive: Input.ctrlHeld || dragging || menuOpen

        // saved monitor gone (other port / unplugged): the external monitor, else the laptop,
        // and kept inside that screen (the saved spot comes back with the monitor)
        screen: Quickshell.screens.find(s => s.name === cfg.screenName)
                ?? Quickshell.screens.find(s => s.name !== "eDP-1" && s.name !== "PHONE") ?? Quickshell.screens[0]
        anchors { top: true; left: true }
        margins {
            left: screen ? Math.max(-orbSize / 2, Math.min(cfg.x, screen.width - orbSize / 2)) : cfg.x
            top: screen ? Math.max(-orbSize / 2, Math.min(cfg.y, screen.height - orbSize / 2)) : cfg.y
        }
        implicitWidth: orbSize + (menuOpen ? menu.width + 12 : 0)
        implicitHeight: Math.max(orbSize, menuOpen ? menu.height : 0)
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: cfg.onTop ? WlrLayer.Overlay : WlrLayer.Bottom
        WlrLayershell.namespace: "helium-orb"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        // click-through unless Ctrl is held (or a drag / the menu is in progress)
        mask: interactive ? hitRegion : emptyRegion
        Region { id: emptyRegion }
        Region { id: hitRegion; item: hitArea }

        Item {
            id: hitArea
            width: win.implicitWidth
            height: win.implicitHeight
        }

        Jarvis {
            visible: cfg.style <= 1
            coreDetail: cfg.style === 1 ? 1 : 2      // Jarvis Geodesic: 80 facets (20 looked too bare)
            coreBoost: Agents.phase === "writing" ? 6 : Agents.phase === "thinking" ? 3 : 1
            thinking: Agents.working
            width: win.orbSize
            height: win.orbSize
            level: root.bass
            wave: root.mid
            sparkle: cfg.sparkle ? root.treble : 0
            lean: root.leanValue
            active: root.active
            running: visible && (root.active || cfg.breathe || Agents.phase !== "idle")
            // core: cyan while an agent works, else agent limit green up to 50% / orange above
            // (palette colour when off / no data)
            wireColor: Agents.working ? "#00e5ff" : cfg.status && Agents.peak >= 0 ? (Agents.peak > 0.5 ? "#ff9f1c" : "#4eba65") : root.palettes[cfg.palette][0]
            ringColor: Agents.working ? "#00b8d4" : root.palettes[cfg.palette][1]
            dustColor: Agents.working ? "#00e5ff" : root.palettes[cfg.palette][2]
            bandsL: root.bandsL
            bandsR: root.bandsR
            gauges: cfg.status
            ram: SysStats.ram
            cpu: SysStats.cpu
        }

        OrbGeo {
            visible: cfg.style === 2
            width: win.orbSize
            height: win.orbSize
            level: root.bass
            active: root.active
            running: visible && (root.active || cfg.breathe || Agents.phase !== "idle")
            wireColor: cfg.status && Agents.peak >= 0 ? (Agents.peak > 0.5 ? "#ff9f1c" : "#4eba65") : root.palettes[cfg.palette][0]
            ringColor: root.palettes[cfg.palette][1]
        }

        // sound stops: back to the quiet look after 2 s
        Timer {
            interval: 500
            repeat: true
            running: root.active
            onTriggered: {
                if (root.active && Date.now() - root.lastSound > 2000) {
                    root.active = false
                    root.bass = root.mid = root.treble = root.leanValue = 0
                    root.bandsL = root.bandsR = [0, 0, 0, 0, 0, 0, 0, 0]
                }
            }
        }

        MouseArea {
            width: win.orbSize
            height: win.orbSize
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: win.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
            onPressed: mouse => {
                if (mouse.button === Qt.RightButton) { win.menuOpen = !win.menuOpen; return }
                win.dragging = true
                win.pressX = mouse.x
                win.pressY = mouse.y
            }
            onPositionChanged: mouse => {
                if (!win.dragging) return
                // global centre of the orb after this move
                let gx = win.screen.x + cfg.x + (mouse.x - win.pressX) + win.orbSize / 2
                let gy = win.screen.y + cfg.y + (mouse.y - win.pressY) + win.orbSize / 2
                const target = Quickshell.screens.find(s => gx >= s.x && gx < s.x + s.width && gy >= s.y && gy < s.y + s.height) ?? win.screen
                const half = win.orbSize / 2
                cfg.x = Math.round(Math.max(-half, Math.min(target.width - half, gx - target.x - half)))
                cfg.y = Math.round(Math.max(-half, Math.min(target.height - half, gy - target.y - half)))
                if (target.name !== cfg.screenName) cfg.screenName = target.name
            }
            onReleased: win.dragging = false
        }

        // ---- settings menu (Ctrl + right click) ----
        Rectangle {
            id: menu
            visible: win.menuOpen
            x: win.orbSize + 12
            width: 260
            height: menuCol.implicitHeight + 28
            radius: 14
            color: "#e6101010"
            border.color: "#33ffffff"

            component Choice: Rectangle {
                property string label
                property bool selected
                signal picked()
                implicitWidth: t.implicitWidth + 20
                implicitHeight: 28
                radius: 8
                color: selected ? "#55ff9f1c" : (ma.containsMouse ? "#22ffffff" : "#11ffffff")
                Text { id: t; anchors.centerIn: parent; text: parent.label; color: "#e6e6e6"; font.pixelSize: 12 }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: parent.picked() }
            }
            component Heading: Text { color: "#8a8a8a"; font.pixelSize: 11; font.bold: true }

            Column {
                id: menuCol
                x: 14; y: 14
                width: parent.width - 28
                spacing: 8

                Heading { text: "STATUS" }
                Text {
                    width: parent.width; wrapMode: Text.WordWrap
                    color: "#e6e6e6"; font.pixelSize: 12
                    text: "Agent " + (Agents.peak < 0 ? "–" : Math.round(Agents.peak * 100) + "%")
                          + "  ·  RAM " + Math.round(SysStats.ram * 100) + "%  ·  CPU " + Math.round(SysStats.cpu * 100) + "%"
                }
                Choice { label: "Status rings"; selected: cfg.status; onPicked: cfg.status = !cfg.status }
                Heading { text: "SIZE" }
                Flow {
                    width: parent.width; spacing: 6
                    Repeater {
                        model: ["S", "M", "L", "XL"]
                        Choice { required property int index; required property string modelData
                                 label: modelData; selected: cfg.sizeIndex === index; onPicked: cfg.sizeIndex = index }
                    }
                }
                Heading { text: "STYLE" }
                Flow {
                    width: parent.width; spacing: 6
                    Repeater {
                        model: root.styles
                        Choice { required property int index; required property string modelData
                                 label: modelData; selected: cfg.style === index; onPicked: cfg.style = index }
                    }
                }
                Heading { text: "COLORS" }
                Flow {
                    width: parent.width; spacing: 6
                    Repeater {
                        model: Object.keys(root.palettes)
                        Choice { required property string modelData
                                 label: modelData; selected: cfg.palette === modelData; onPicked: cfg.palette = modelData }
                    }
                }
                Heading { text: "REACTS TO" }
                Flow {
                    width: parent.width; spacing: 6
                    Choice { label: "Stereo lean"; selected: cfg.lean; onPicked: cfg.lean = !cfg.lean }
                    Choice { label: "Sparkle"; selected: cfg.sparkle; onPicked: cfg.sparkle = !cfg.sparkle }
                    Choice { label: "Breathe when quiet"; selected: cfg.breathe; onPicked: cfg.breathe = !cfg.breathe }
                }
                Heading { text: "SENSITIVITY " + cfg.gain.toFixed(1) + "  (1-9)" }
                Flow {
                    width: parent.width; spacing: 6
                    Choice { label: "−"; onPicked: cfg.gain = Math.max(1, cfg.gain - 0.5) }
                    Choice { label: "+"; onPicked: cfg.gain = Math.min(9, cfg.gain + 0.5) }
                }
                Heading { text: "LAYER" }
                Flow {
                    width: parent.width; spacing: 6
                    Choice { label: "Above windows"; selected: cfg.onTop; onPicked: cfg.onTop = true }
                    Choice { label: "Behind windows"; selected: !cfg.onTop; onPicked: cfg.onTop = false }
                }
                Choice { label: "Done"; onPicked: win.menuOpen = false }
            }
        }
    }

    // qs -c helium ipc call orb menu   (opens the settings without the mouse)
    IpcHandler {
        target: "orb"
        function menu(): void { win.menuOpen = !win.menuOpen }
        function reset(): void { cfg.x = 200; cfg.y = 200; cfg.screenName = "" }
        function palette(name: string): void { if (root.palettes[name]) cfg.palette = name }   // helium-mode
    }
}
