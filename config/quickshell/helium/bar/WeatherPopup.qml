// Omarchy-style weather: big current conditions, the next 12 hours, 7 days with a
// range bar per day (where its low / high sit in the week's range).
import QtQuick
import QtQuick.Layouts
import ".."

Popup {
    id: popup
    contentWidth: Math.round(440 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    onVisibleChanged: if (visible) WeatherData.refresh()

    readonly property var cur: WeatherData.current
    readonly property real weekMin: WeatherData.days.length ? Math.min(...WeatherData.days.map(d => d.min)) : 0
    readonly property real weekMax: WeatherData.days.length ? Math.max(...WeatherData.days.map(d => d.max)) : 1

    component Label: Text { color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(14 * popup.s) }
    component Small: Label { color: Theme.dim; font.pixelSize: Math.round(12 * popup.s) }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(14 * popup.s)

        // hero
        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(14 * popup.s)
            Glyph { name: popup.cur ? WeatherData.info(popup.cur.code, popup.cur.day)[0] : "cloud"; size: 52 * popup.s; color: Theme.accent }
            ColumnLayout {
                spacing: 0
                Label { text: popup.cur ? Math.round(popup.cur.temp) + "°" : "–"; font.pixelSize: Math.round(40 * popup.s); font.bold: true }
                Small { text: popup.cur ? WeatherData.info(popup.cur.code, popup.cur.day)[1] + "  ·  feels " + Math.round(popup.cur.feels) + "°" : "" }
            }
            Item { Layout.fillWidth: true }
            ColumnLayout {
                spacing: Math.round(3 * popup.s)
                Label { Layout.alignment: Qt.AlignRight; text: WeatherData.place; font.bold: true }
                Small { Layout.alignment: Qt.AlignRight; text: popup.cur ? "humidity " + popup.cur.humidity + "%  ·  wind " + Math.round(popup.cur.wind) + " km/h" : "" }
                Small { Layout.alignment: Qt.AlignRight; text: popup.cur ? "UV " + Math.round(popup.cur.uv) + "  ·  ↑" + WeatherData.sunrise + "  ↓" + WeatherData.sunset : "" }
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }

        // next 12 hours
        Row {
            Layout.alignment: Qt.AlignHCenter
            spacing: 0
            Repeater {
                model: WeatherData.hours
                delegate: Column {
                    required property var modelData
                    width: Math.round(33 * popup.s)
                    spacing: Math.round(4 * popup.s)
                    Small { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(parent.modelData.time, "h AP").replace(" ", "").toLowerCase(); font.pixelSize: Math.round(10 * popup.s) }
                    Glyph { anchors.horizontalCenter: parent.horizontalCenter; name: WeatherData.info(parent.modelData.code, parent.modelData.day)[0]; size: 16 * popup.s }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(parent.modelData.temp) + "°"; font.pixelSize: Math.round(12 * popup.s) }
                }
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }

        // 7 days
        Repeater {
            model: WeatherData.days
            delegate: RowLayout {
                required property var modelData
                required property int index
                Layout.fillWidth: true
                spacing: Math.round(10 * popup.s)
                Label { Layout.preferredWidth: Math.round(52 * popup.s); text: index === 0 ? "Today" : Qt.formatDate(modelData.date, "ddd"); font.bold: index === 0 }
                Glyph { Layout.preferredWidth: Math.round(22 * popup.s); name: WeatherData.info(modelData.code, true)[0]; size: 16 * popup.s }
                Small { Layout.preferredWidth: Math.round(36 * popup.s); text: modelData.rain > 0 ? modelData.rain + "%" : "" }
                Small { Layout.preferredWidth: Math.round(30 * popup.s); horizontalAlignment: Text.AlignRight; text: Math.round(modelData.min) + "°" }
                Item {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(6 * popup.s)
                    readonly property real span: Math.max(1, popup.weekMax - popup.weekMin)
                    Rectangle { anchors.fill: parent; radius: height / 2; color: Theme.alpha(Theme.text, 0.12) }
                    Rectangle {
                        x: parent.width * (modelData.min - popup.weekMin) / parent.span
                        width: Math.max(height, parent.width * (modelData.max - modelData.min) / parent.span)
                        height: parent.height; radius: height / 2
                        color: Theme.alpha(Theme.accent, 0.8)
                    }
                }
                Label { Layout.preferredWidth: Math.round(30 * popup.s); text: Math.round(modelData.max) + "°" }
            }
        }
    }
}
