// Icon + temperature from our own Open-Meteo fetch (WeatherData). Click: weather popup.
import QtQuick
import Quickshell.Hyprland
import ".."

Pill {
    id: pill
    readonly property var cur: WeatherData.current
    visible: cur !== null
    icon: cur ? WeatherData.info(cur.code, cur.day)[0] : ""
    label: cur ? Math.round(cur.temp) + "°C" : ""
    onClicked: popup.visible = !popup.visible
    WeatherPopup { id: popup; anchorItem: pill; s: pill.s }
    Connections {
        target: BarIpc
        function onToggled(name) {
            if (name === "weather" && pill.screen && Hyprland.focusedMonitor && Hyprland.focusedMonitor.name === pill.screen.name)
                popup.visible = !popup.visible
        }
    }
}
