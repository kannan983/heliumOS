// Share picker. An app asks to share (Teams, Meet, OBS...) -> xdg-desktop-portal-hyprland runs
// ~/.local/bin/helium-share-pick -> `qs -c helium ipc call share pick` opens this on the focused screen.
// Three tabs (Tab / click): Workspaces (default: the mode's workspaces with windows; a shared
// workspace keeps streaming while you work on another), Windows, Screens. Click / 1-9 / arrows +
// Enter = share it, Esc or 30 s = cancel. The answer goes to $XDG_RUNTIME_DIR/helium/share-pick
// ("workspace-id:<id>", "window:0x<address>" (the script turns it into xdph's handle),
// "screen:<name>" or "cancel"), which the script waits for.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: sp
    property int sel: 0
    property int kind: 0                      // 0 workspaces, 1 windows, 2 screens
    readonly property var kinds: ["Workspaces", "Windows", "Screens"]
    property var items: []
    readonly property real s: Theme.scaleFor(screen)
    readonly property real cardH: Math.round((kind === 2 ? 220 : 170) * s)
    readonly property string resultPath: Quickshell.env("XDG_RUNTIME_DIR") + "/helium/share-pick"

    visible: false
    screen: Quickshell.screens.find(q => Hyprland.focusedMonitor && q.name === Hyprland.focusedMonitor.name) ?? null
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "helium-share-picker"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

    function cls(t) { return (t.lastIpcObject && t.lastIpcObject.class) || "" }
    function nice(c) { return c.replace(/^com\.mitchellh\./, "").replace(/-for-linux$/, "").replace(/-browser$/, "").replace(/^brave-(.+)__-Default$/, "$1") }
    function slot(id) { return String((id - 1) % 10 + 1) }   // 1-10 within the mode
    function mine(id) { return id > Mode.base && id <= Mode.base + 10 }
    function teams(list) { return list.some(t => /teams/i.test(cls(t))) }
    function screenApps(q) {
        const m = Hyprland.monitorFor(q)
        const ws = m && m.activeWorkspace
        return ws ? ws.toplevels.values : []
    }

    function load() {
        if (kind === 0)
            items = Hyprland.workspaces.values.filter(w => mine(w.id) && w.toplevels.values.length > 0).sort((a, b) => a.id - b.id)
        else if (kind === 1)
            items = Hyprland.toplevels.values.filter(t => t.workspace && mine(t.workspace.id))
                        .sort((a, b) => a.workspace.id - b.workspace.id)
        else
            items = Quickshell.screens
        const apps = i => kind === 0 ? items[i].toplevels.values : kind === 1 ? [items[i]] : screenApps(items[i])
        let i = 0
        while (i < items.length && teams(apps(i))) i++
        sel = i < items.length ? i : 0
    }
    function setKind(k) { kind = (k + kinds.length) % kinds.length; load() }

    function open() {
        Hyprland.refreshToplevels()
        Hyprland.refreshWorkspaces()
        kind = 0
        load()
        visible = true
        giveUp.restart()
    }
    function answer(v) {
        if (!visible) return
        visible = false
        giveUp.stop()
        Quickshell.execDetached(["sh", "-c", "mkdir -p \"${2%/*}\" && printf %s \"$1\" > \"$2.tmp\" && mv \"$2.tmp\" \"$2\"", "sh", v, resultPath])
    }
    function pick(i) {
        if (i < 0 || i >= items.length) return
        const it = items[i]
        answer(kind === 0 ? "workspace-id:" + it.id : kind === 1 ? "window:0x" + it.address : "screen:" + it.name)
    }

    IpcHandler {
        target: "share"
        function pick(): void { sp.open() }
        function choose(n: int): void { sp.pick(n - 1) }   // test / scripts: 1 = first card of the open tab
        function tab(k: int): void { sp.setKind(k) }        // 0 workspaces, 1 windows, 2 screens
        function cancel(): void { sp.answer("cancel") }
    }
    Timer { id: giveUp; interval: 30000; onTriggered: sp.answer("cancel") }

    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.85) }
    MouseArea { anchors.fill: parent; onClicked: sp.answer("cancel") }   // click outside the cards = cancel

    Item {
        anchors.fill: parent
        focus: sp.visible
        Keys.onPressed: e => {
            const n = Math.max(1, sp.items.length)
            if (e.key === Qt.Key_Escape) sp.answer("cancel")
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) sp.pick(sp.sel)
            else if (e.key === Qt.Key_Tab) sp.setKind(sp.kind + 1)
            else if (e.key === Qt.Key_Backtab) sp.setKind(sp.kind - 1)
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) sp.sel = (sp.sel - 1 + n) % n
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) sp.sel = (sp.sel + 1) % n
            else if (e.key >= Qt.Key_1 && e.key <= Qt.Key_9) sp.pick(e.key - Qt.Key_1)
            else return
            e.accepted = true
        }
    }

    Column {
        anchors.centerIn: parent
        width: Math.round(sp.width * 0.9)
        spacing: Math.round(24 * sp.s)

        Row {   // tabs
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(10 * sp.s)
            Repeater {
                model: sp.kinds
                Rectangle {
                    required property string modelData
                    required property int index
                    readonly property bool on: index === sp.kind
                    width: tabText.implicitWidth + Math.round(32 * sp.s)
                    height: Math.round(40 * sp.s)
                    radius: height / 2
                    color: on ? Theme.accent : Theme.alpha(Theme.text, 0.08)
                    Text {
                        id: tabText
                        anchors.centerIn: parent
                        text: parent.modelData
                        color: parent.on ? Theme.popupBg : Theme.text
                        font.family: Theme.fontFamily; font.pixelSize: Math.round(17 * sp.s); font.bold: parent.on
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sp.setKind(parent.index) }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: sp.items.length === 0
            text: sp.kind === 0 ? "No workspace with windows in this mode" : "Nothing to share here"
            color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(15 * sp.s)
        }

        Flow {
            id: flow
            readonly property real cardW: Math.round(sp.cardH * 16 / 10)
            readonly property int perRow: Math.max(1, Math.floor((parent.width + spacing) / (cardW + spacing)))
            width: Math.min(parent.width, sp.kind === 2   // screens: varied widths -> their sum, so the row centres
                ? sp.items.reduce((a, q) => a + Math.round(sp.cardH * q.width / Math.max(1, q.height)) + spacing, -spacing)
                : perRow * (cardW + spacing) - spacing)
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Math.round(22 * sp.s)

            Repeater {
                model: sp.visible ? sp.items : []
                Column {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property bool current: index === sp.sel
                    // the monitor the picture is shaped like
                    readonly property var mon: sp.kind === 0 ? modelData.monitor : sp.kind === 1 ? (modelData.workspace ? modelData.workspace.monitor : null) : null
                    readonly property var wins: sp.kind === 0 ? modelData.toplevels.values : sp.kind === 1 ? [modelData] : sp.screenApps(modelData)
                    width: sp.kind === 2 ? Math.round(sp.cardH * modelData.width / Math.max(1, modelData.height)) : flow.cardW
                    spacing: Math.round(8 * sp.s)
                    scale: current ? 1 : 0.94
                    opacity: current ? 1 : 0.7
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                    Rectangle {
                        width: parent.width
                        height: sp.cardH
                        radius: Math.round(12 * sp.s)
                        color: Theme.popupBg
                        border.width: card.current ? Math.round(3 * sp.s) : 1
                        border.color: card.current ? Theme.accent : Theme.border
                        clip: true

                        ScreencopyView {   // screen: live
                            visible: sp.kind === 2
                            anchors.fill: parent
                            anchors.margins: Math.round(4 * sp.s)
                            captureSource: sp.kind === 2 ? card.modelData : null
                            live: true
                            constraintSize: Qt.size(width, height)
                        }
                        ScreencopyView {   // window: one snapshot, fitted
                            visible: sp.kind === 1
                            anchors.fill: parent
                            anchors.margins: Math.round(6 * sp.s)
                            captureSource: sp.kind === 1 ? card.modelData.wayland : null
                            live: false
                            constraintSize: Qt.size(width, height)
                        }
                        Item {   // workspace: its windows laid out like on screen (snapshots)
                            id: mini
                            visible: sp.kind === 0
                            anchors.fill: parent
                            anchors.margins: Math.round(6 * sp.s)
                            readonly property real k: card.mon ? Math.min(width / (card.mon.width / card.mon.scale), height / (card.mon.height / card.mon.scale)) : 1
                            Repeater {
                                model: sp.kind === 0 ? card.wins : []
                                Item {
                                    id: tile
                                    required property var modelData
                                    readonly property var ipc: modelData.lastIpcObject || {}
                                    readonly property var at: ipc.at || [0, 0]
                                    readonly property var size: ipc.size || [0, 0]
                                    x: (at[0] - (card.mon ? card.mon.x : 0)) * mini.k
                                    y: (at[1] - (card.mon ? card.mon.y : 0)) * mini.k
                                    width: size[0] * mini.k
                                    height: size[1] * mini.k
                                    ScreencopyView {
                                        anchors.fill: parent
                                        captureSource: tile.modelData.wayland
                                        live: false
                                        constraintSize: Qt.size(tile.width, tile.height)
                                    }
                                    Rectangle { anchors.fill: parent; color: "transparent"; border.color: Theme.alpha(Theme.text, 0.27); radius: 4 }
                                }
                            }
                        }
                        Rectangle {   // the number key
                            visible: card.index < 9
                            x: Math.round(8 * sp.s); y: x
                            width: Math.round(28 * sp.s); height: width; radius: width / 2
                            color: card.current ? Theme.accent : Qt.rgba(0, 0, 0, 0.6)
                            Text { anchors.centerIn: parent; text: card.index + 1; color: card.current ? Theme.popupBg : Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(14 * sp.s); font.bold: true }
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: sp.sel = card.index
                            onClicked: sp.pick(card.index)
                        }
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: sp.kind === 0 ? "Workspace " + sp.slot(card.modelData.id)
                            : sp.kind === 1 ? sp.nice(sp.cls(card.modelData)) + "  ·  ws " + (card.modelData.workspace ? sp.slot(card.modelData.workspace.id) : "")
                            : (card.modelData.name === "eDP-1" ? "Laptop" : (card.modelData.model || card.modelData.name))
                        color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(16 * sp.s); font.bold: true
                    }
                    Text {
                        width: parent.width
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: sp.kind === 1 ? card.modelData.title
                            : card.wins.length ? card.wins.slice(0, 3).map(t => sp.nice(sp.cls(t))).join(", ") : "empty"
                        color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(13 * sp.s)
                    }
                }
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Tab: workspaces / windows / screens  ·  click or 1–9  ·  ← → and Enter  ·  Esc to cancel"
            color: Theme.dim; font.family: Theme.fontFamily; font.pixelSize: Math.round(13 * sp.s)
        }
    }
}
