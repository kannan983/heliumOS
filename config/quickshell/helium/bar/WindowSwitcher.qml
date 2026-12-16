// Window switcher: hold Super and turn the Keychron knob. Every window of the current mode
// (its ten workspaces) fans out on an arc at the bottom of the focused screen; each knob step
// moves one, letting go of Super focuses the picked window (and goes to its workspace).
// Hyprland sends the knob steps as global shortcuts helium:switchNext / switchPrev (hyprland.lua,
// "Window switcher"), and helium:switchCommit once Super is up (Hyprland polls hl.is_key_down:
// apps never see Super, and a release bind on it is dropped after another key). While open this
// also takes the keyboard: Esc = cancel, any other key = pick, 8 s without a step closes it.
// Super+Ctrl + knob (helium:wsNext / wsPrev): the mode's ten workspaces instead, each a small
// layout of its windows; letting go of Super goes to the picked one.
// The window only exists while it is open; the picked window's preview is live, the others
// are captured once.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import ".."

PanelWindow {
    id: sw
    property string kind: "windows"   // or "workspaces"
    property var wins: []             // windows: toplevels; workspaces: { id, n, ws, wins }
    property int sel: 0
    readonly property real s: Theme.scaleFor(screen)
    readonly property real cardW: Math.round(380 * s)
    readonly property real cardH: Math.round(240 * s)

    visible: false
    screen: Quickshell.screens.find(q => Hyprland.focusedMonitor && q.name === Hyprland.focusedMonitor.name) ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    mask: Region {}
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "helium-switcher"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function open(k) {
        Hyprland.refreshToplevels()
        const lo = Mode.base, hi = Mode.base + 10
        const list = Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id > lo && t.workspace.id <= hi)
        const pos = t => (t.lastIpcObject && t.lastIpcObject.at) || [0, 0]
        list.sort((a, b) => a.workspace.id - b.workspace.id || pos(a)[0] - pos(b)[0] || pos(a)[1] - pos(b)[1])
        // Hyprland.activeToplevel can be null; the Wayland side knows the focused window
        const active = list.find(t => t.wayland && t.wayland.activated)
        kind = k
        if (k === "workspaces") {
            const items = []
            for (let n = 1; n <= 10; n++) {
                const id = lo + n
                items.push({ id: id, n: n, ws: Hyprland.workspaces.values.find(w => w.id === id) ?? null,
                             wins: list.filter(t => t.workspace.id === id) })
            }
            const cur = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : (active ? active.workspace.id : lo + 1)
            wins = items
            sel = Math.max(0, items.findIndex(i => i.id === cur))
        } else {
            if (list.length === 0) return false
            wins = list
            sel = Math.max(0, list.indexOf(active))
        }
        path.positionViewAtIndex(sel, PathView.Center)
        visible = true
        return true
    }
    function step(k, d) {
        if ((!visible || kind !== k) && !open(k)) return
        sel = (sel + d + wins.length) % wins.length
        idle.restart()
    }
    function close() { visible = false; wins = []; idle.stop() }
    function commit() {
        if (!visible) return
        const t = wins[sel]
        const k = kind
        close()
        if (!t) return
        if (k === "workspaces") {
            if (!Hyprland.focusedWorkspace || Hyprland.focusedWorkspace.id !== t.id)
                Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ workspace = '" + t.id + "' }))"])
        } else if (!(t.wayland && t.wayland.activated)) {
            Quickshell.execDetached(["hyprctl", "eval", "hl.dispatch(hl.dsp.focus({ window = 'address:0x" + t.address + "' }))"])
        }
    }

    GlobalShortcut { appid: "helium"; name: "switchNext"; description: "Window switcher: next"; onPressed: sw.step("windows", 1) }
    GlobalShortcut { appid: "helium"; name: "switchPrev"; description: "Window switcher: previous"; onPressed: sw.step("windows", -1) }
    GlobalShortcut { appid: "helium"; name: "wsNext"; description: "Workspace switcher: next"; onPressed: sw.step("workspaces", 1) }
    GlobalShortcut { appid: "helium"; name: "wsPrev"; description: "Workspace switcher: previous"; onPressed: sw.step("workspaces", -1) }
    GlobalShortcut { appid: "helium"; name: "switchCommit"; description: "Window switcher: pick"; onPressed: sw.commit() }
    Timer { id: idle; interval: 8000; onTriggered: sw.close() }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onPressed: e => {
            if (e.isAutoRepeat || e.key === Qt.Key_VolumeUp || e.key === Qt.Key_VolumeDown) return
            if (e.key === Qt.Key_Super_L || e.key === Qt.Key_Super_R || e.key === Qt.Key_Meta) return
            if (e.key === Qt.Key_Escape) sw.close(); else sw.commit()
        }
    }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.6) }

    PathView {
        id: path
        anchors.fill: parent
        model: sw.wins
        currentIndex: sw.sel
        interactive: false
        pathItemCount: Math.min(sw.wins.length, 9)
        preferredHighlightBegin: 0.5
        preferredHighlightEnd: 0.5
        highlightRangeMode: PathView.StrictlyEnforceRange
        highlightMoveDuration: 220
        // a dome along the bottom: the picked window high and big in the middle, the rest
        // falling away smaller and dimmer to both sides
        path: Path {
            startX: sw.width * 0.04; startY: sw.height - sw.cardH * 0.7
            PathAttribute { name: "k"; value: 0.55 }
            PathAttribute { name: "z"; value: 0 }
            PathQuad { x: sw.width * 0.5; y: sw.height - sw.cardH * 1.25; controlX: sw.width * 0.25; controlY: sw.height - sw.cardH * 1.25 }
            PathAttribute { name: "k"; value: 1.0 }
            PathAttribute { name: "z"; value: 10 }
            PathQuad { x: sw.width * 0.96; y: sw.height - sw.cardH * 0.7; controlX: sw.width * 0.75; controlY: sw.height - sw.cardH * 1.25 }
            PathAttribute { name: "k"; value: 0.55 }
            PathAttribute { name: "z"; value: 0 }
        }

        delegate: Item {
            id: card
            required property var modelData
            required property int index
            readonly property bool current: PathView.isCurrentItem
            readonly property bool isWs: sw.kind === "workspaces"
            readonly property var ipc: isWs ? {} : (modelData.lastIpcObject || {})
            width: sw.cardW
            height: sw.cardH + Math.round(44 * sw.s)
            scale: PathView.k ?? 1
            z: PathView.z ?? 0
            opacity: current ? 1 : 0.35 + 0.5 * ((PathView.k ?? 1) - 0.55) / 0.45
            transformOrigin: Item.Bottom

            Rectangle {
                id: frame
                width: sw.cardW
                height: sw.cardH
                radius: Math.round(12 * sw.s)
                color: Theme.popupBg
                border.width: card.current ? Math.round(3 * sw.s) : 1
                border.color: card.current ? Theme.accent : Theme.border
                clip: true
                ScreencopyView {
                    visible: !card.isWs
                    anchors.fill: parent
                    anchors.margins: Math.round(4 * sw.s)
                    captureSource: card.isWs ? null : card.modelData.wayland
                    live: card.current
                    constraintSize: Qt.size(width, height)
                }
                Item {   // workspace: its windows where they sit on its screen, scaled to fit
                    id: mini
                    visible: card.isWs
                    readonly property var mon: card.isWs && card.modelData.ws ? card.modelData.ws.monitor : null
                    readonly property real monW: mon ? mon.width / mon.scale : 1920
                    readonly property real monH: mon ? mon.height / mon.scale : 1080
                    readonly property real k: Math.min((frame.width - 8) / monW, (frame.height - 8) / monH)
                    width: monW * k; height: monH * k
                    anchors.centerIn: parent
                    Text {
                        anchors.centerIn: parent
                        visible: card.isWs && card.modelData.wins.length === 0
                        text: "Empty"
                        color: Theme.dim
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(16 * sw.s)
                    }
                    Repeater {
                        model: card.isWs ? card.modelData.wins : []
                        delegate: Item {
                            id: tile
                            required property var modelData
                            readonly property var ipc: modelData.lastIpcObject || {}
                            readonly property var at: ipc.at || [0, 0]
                            readonly property var size: ipc.size || [0, 0]
                            x: (at[0] - (mini.mon ? mini.mon.x : 0)) * mini.k
                            y: (at[1] - (mini.mon ? mini.mon.y : 0)) * mini.k
                            width: size[0] * mini.k
                            height: size[1] * mini.k
                            ScreencopyView {
                                anchors.fill: parent
                                captureSource: tile.modelData.wayland
                                live: false
                                constraintSize: Qt.size(tile.width, tile.height)
                            }
                            Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.alpha(Theme.text, 0.27); radius: 3 }
                        }
                    }
                }
                Rectangle {   // workspace number, as the bar shows it (1-10)
                    anchors { top: parent.top; left: parent.left; margins: Math.round(8 * sw.s) }
                    width: Math.round(28 * sw.s); height: width; radius: width / 2
                    color: card.current ? Theme.accent : Theme.alpha(Theme.bg, 0.85)
                    Text {
                        anchors.centerIn: parent
                        text: card.isWs ? card.modelData.n : (card.modelData.workspace ? card.modelData.workspace.id - Mode.base : "")
                        color: card.current ? Theme.accentText : Theme.text
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(14 * sw.s)
                        font.bold: true
                    }
                }
            }
            Text {
                anchors { top: frame.bottom; topMargin: Math.round(8 * sw.s); horizontalCenter: frame.horizontalCenter }
                width: sw.cardW
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: card.isWs ? "Workspace " + card.modelData.n + (card.modelData.wins.length ? "  ·  " + card.modelData.wins.length + (card.modelData.wins.length === 1 ? " window" : " windows") : "")
                                : (card.modelData.title || card.ipc.class || "")
                color: card.current ? Theme.text : Theme.dim
                font.family: Theme.fontFamily
                font.pixelSize: Math.round(15 * sw.s)
                font.bold: card.current
            }
        }
    }
}
