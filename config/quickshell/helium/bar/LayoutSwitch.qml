// Tiling layout of this monitor's workspace (dwindle / master / scrolling / monocle).
// Click: pick one. Scroll: cycle. Per workspace, like Super+L (a Hyprland reload resets it).
import QtQuick
import Quickshell
import Quickshell.Hyprland
import ".."

Pill {
    id: pill
    ipcName: "layout"
    dropdown: popup
    readonly property var layouts: [
        { id: "dwindle",   icon: "layout-dashboard", label: "Dwindle",   about: "Each new window splits the last one" },
        { id: "master",    icon: "layout-sidebar",   label: "Master",    about: "One big window, the rest stacked beside it" },
        { id: "scrolling", icon: "columns-3",        label: "Scrolling", about: "Columns on an endless strip, scroll through them" },
        { id: "monocle",   icon: "app-window",       label: "Monocle",   about: "One window at a time, full size" }
    ]
    readonly property var ws: Hyprland.workspaces.values.find(w => w.active && w.monitor && screen && w.monitor.name === screen.name) ?? null
    readonly property string current: ws && ws.lastIpcObject ? (ws.lastIpcObject.tiledLayout || "dwindle") : "dwindle"
    readonly property var info: layouts.find(l => l.id === current) ?? layouts[0]
    icon: info.icon

    function set(id) {
        if (!ws) return
        Quickshell.execDetached(["hyprctl", "eval", "hl.workspace_rule({ workspace = '" + ws.id + "', layout = '" + id + "' })"])
        refreshSoon.restart()
    }
    Timer { id: refreshSoon; interval: 200; onTriggered: Hyprland.refreshWorkspaces() }
    // the layout can change from Super+L too: re-read when the workspace changes or the popup opens
    Connections { target: Hyprland; function onFocusedWorkspaceChanged() { refreshSoon.restart() } }
    // Super+L sends `helium-qs bar toggle layout-refresh` (Hyprland has no event for a layout change)
    Connections { target: BarIpc; function onToggled(name) { if (name === "layout-refresh") refreshSoon.restart() } }

    onClicked: { Hyprland.refreshWorkspaces(); popup.visible = !popup.visible }
    onScrolled: step => {
        const i = layouts.findIndex(l => l.id === current)
        set(layouts[(i + (step > 0 ? -1 : 1) + layouts.length) % layouts.length].id)
    }
    LayoutPopup { id: popup; anchorItem: pill; s: pill.s; lay: pill }
}
