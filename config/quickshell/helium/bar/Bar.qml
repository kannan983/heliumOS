// The helium top bar (one per monitor): floating, rounded, Noctalia-style capsules.
//   left:   mini orb (launcher) · workspaces · layout · mode
//   centre: clock (Omarchy calendar; right click = format) · world clock (cities + globe) · weather
//   right:  updates · agents · tray · notifications · bluetooth · tailscale · speed test · DNS ·
//           wifi · volume · brightness · battery · control centre · power  (all Quickshell drop-downs)
// Noctalia keeps notifications (popups/history), lock screen, launcher, OSD and wallpaper.
import QtQuick
import Quickshell
import Quickshell.Wayland
import ".."

PanelWindow {
    id: bar
    readonly property real s: Theme.scaleFor(screen)
    readonly property bool laptop: !!screen && (screen.name === "eDP-1" || screen.name === "PHONE")   // PHONE = small VNC screen: same compact bar
    readonly property int barHeight: Math.round(44 * s)
    readonly property int gap: Math.round(8 * s)

    anchors { top: true; left: true; right: true }
    margins { top: 8; left: 12; right: 12 }
    implicitHeight: barHeight
    exclusiveZone: barHeight
    color: "transparent"
    WlrLayershell.namespace: "helium-bar"
    WlrLayershell.layer: WlrLayer.Top

    Rectangle {
        anchors.fill: parent
        radius: Math.round(12 * bar.s)
        color: Theme.bg
    }

    Row {
        id: left
        anchors.left: parent.left
        anchors.leftMargin: bar.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: bar.gap
        MiniOrb { s: bar.s }
        Workspaces { s: bar.s; screen: bar.screen }
        LayoutSwitch { s: bar.s; screen: bar.screen }
        ModeChip { s: bar.s; screen: bar.screen }
    }

    // centred, but slides left on narrow screens (laptop) instead of running under the right group
    Row {
        id: center
        x: Math.max(left.x + left.width + bar.gap * 2, Math.min((bar.width - width) / 2, right.x - bar.gap * 2 - width))
        anchors.verticalCenter: parent.verticalCenter
        spacing: bar.gap
        Clock { s: bar.s; screen: bar.screen }
        WorldClock { s: bar.s; screen: bar.screen }
        Weather { s: bar.s; screen: bar.screen; visible: !bar.laptop && cur !== null }   // laptop: no room
    }

    // every icon opens its own drop-down under it (helium-qs bar toggle <name> works too)
    Row {
        id: right
        anchors.right: parent.right
        anchors.rightMargin: bar.gap
        anchors.verticalCenter: parent.verticalCenter
        spacing: bar.gap
        OmalistPill { s: bar.s }
        Updates { s: bar.s; visible: !bar.laptop && count > 0 }   // laptop: no room
        AgentIcon { s: bar.s; screen: bar.screen }
        Tray { s: bar.s; barWindow: bar }
        AwakePill { s: bar.s }
        Bell { s: bar.s; screen: bar.screen }
        Bluetooth { s: bar.s; screen: bar.screen }
        Net { s: bar.s; screen: bar.screen }   // Tailscale + DNS + speed test in one 
        Duo { s: bar.s; screen: bar.screen }   // battery + Wi-Fi + volume in one (replaced 3 icons)
        Brightness { id: brightness; s: bar.s; screen: bar.screen; visible: !bar.laptop }   // laptop: slider in the Control Center only (it reads this pill)
        Pill {
            id: cc
            s: bar.s; screen: bar.screen; icon: "adjustments-horizontal"
            ipcName: "control"; dropdown: ccPopup
            onClicked: ccPopup.visible = !ccPopup.visible
            ControlCenterPopup { id: ccPopup; anchorItem: cc; s: bar.s; brightness: brightness }
        }
        Pill {
            id: pw
            s: bar.s; screen: bar.screen; icon: "power"
            ipcName: "power"; dropdown: pwPopup
            onClicked: pwPopup.visible = !pwPopup.visible
            PowerPopup { id: pwPopup; anchorItem: pw; s: bar.s }
        }
    }
}
