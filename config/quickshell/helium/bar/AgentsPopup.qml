// Agents drop-down (Quickshell port of the Noctalia helium/agents panel): one tab per agent,
// limits with reset countdown, tokens by day (last 7), tokens by model. Refresh = re-collect.
import QtQuick
import QtQuick.Layouts
import ".."

Popup {
    id: popup
    contentWidth: Math.round(500 * s)
    contentHeight: Math.min(Math.round(640 * s), col.implicitHeight + Math.round(36 * s))
    function sp(v) { return Math.round(v * s) }

    property int selected: 0
    readonly property var recs: Agents.records
    readonly property var rec: recs.length ? recs[Math.min(selected, recs.length - 1)] : null
    property real now: Date.now()
    Timer { interval: 30000; repeat: true; running: popup.visible; onTriggered: popup.now = Date.now() }
    onVisibleChanged: if (visible) now = Date.now()

    function compact(n) {
        n = Number(n) || 0
        return n >= 1e9 ? (n / 1e9).toFixed(1) + "B" : n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? (n / 1e3).toFixed(1) + "K" : String(n)
    }
    function resetsIn(iso) {
        const ms = Date.parse(iso) - now
        if (!(ms > 0)) return ""
        const m = Math.round(ms / 60000), d = Math.floor(m / 1440), h = Math.floor((m % 1440) / 60)
        return "resets in " + (d > 0 ? d + "d " + h + "h" : h > 0 ? h + "h " + (m % 60) + "m" : (m % 60) + "m")
    }
    function band(p) { return p <= 0.33 ? Theme.good : p <= 0.66 ? Theme.warn : Theme.bad }

    component Label: Text { color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: popup.sp(14) }
    component Small: Label { color: Theme.dim; font.pixelSize: popup.sp(12) }
    component Section: Small { font.bold: true; font.letterSpacing: 1 }
    component Bar: Rectangle {
        property real value
        property color fill: Theme.accent
        Layout.fillWidth: true
        implicitHeight: popup.sp(6); radius: height / 2
        color: Theme.alpha(Theme.text, 0.12)
        Rectangle { width: parent.width * Math.max(0, Math.min(1, parent.value)); height: parent.height; radius: parent.radius; color: parent.fill }
    }

    Flickable {
        anchors.fill: parent
        contentHeight: col.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            width: parent.width
            spacing: popup.sp(12)

            // header
            RowLayout {
                Layout.fillWidth: true
                spacing: popup.sp(12)
                MiniJarvis {
                    implicitWidth: popup.sp(30); implicitHeight: implicitWidth
                    detail: 1
                    color: Theme.text
                    property real t: 0
                    spin: t
                    Timer { interval: 66; repeat: true; running: popup.visible; onTriggered: parent.t += 1.5 }
                }
                ColumnLayout {
                    spacing: 2
                    Layout.fillWidth: true
                    Label { text: popup.rec ? popup.rec.name : "No agent usage yet"; font.pixelSize: popup.sp(20); font.bold: true }
                    Small {
                        text: popup.rec ? (popup.rec.tierLabel || "?") + " plan · today " + popup.compact(popup.rec.todayTotalTokens) + " tokens, "
                                          + (popup.rec.todayPrompts || 0) + " prompts · " + (popup.rec.activeDays || 0) + " active days"
                                        : "Run helium-agent-usage, or use Claude Code / Codex once."
                    }
                }
                Rectangle {
                    implicitWidth: popup.sp(30); implicitHeight: implicitWidth; radius: width / 2
                    color: rm.containsMouse ? Theme.capsuleHover : "transparent"
                    Glyph { anchors.centerIn: parent; name: "refresh"; size: 16 * popup.s }
                    MouseArea { id: rm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Agents.refresh() }
                }
            }

            // tabs
            Row {
                visible: popup.recs.length > 1
                spacing: popup.sp(6)
                Repeater {
                    model: popup.recs
                    Rectangle {
                        required property var modelData
                        required property int index
                        implicitWidth: tabText.implicitWidth + popup.sp(20); implicitHeight: popup.sp(28); radius: popup.sp(8)
                        color: "transparent"
                        border.color: index === popup.selected ? Theme.alpha(Theme.text, 0.35) : "transparent"
                        Label { id: tabText; anchors.centerIn: parent; text: modelData.name; color: index === popup.selected ? Theme.text : Theme.dim }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.selected = index }
                    }
                }
            }

            Section { text: "LIMITS" }
            Repeater {
                model: popup.rec ? (popup.rec.limits || []) : []
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: popup.sp(5)
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: modelData.label; Layout.fillWidth: true }
                        Label { text: Math.round(modelData.percent * 100) + "%"; font.bold: true; color: modelData.percent >= 0.9 ? Theme.bad : Theme.text }
                    }
                    Bar { value: modelData.percent; fill: Theme.alpha(popup.band(modelData.percent), 0.8) }
                    Small { text: popup.resetsIn(modelData.resetsAt) }
                }
            }
            Small { visible: !!popup.rec && !(popup.rec.limits || []).length; text: popup.rec ? (popup.rec.usageStatusText || "No limits reported right now") : "" }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
            Section { text: "TOKENS BY DAY" }
            Repeater {
                id: days
                model: popup.rec ? (popup.rec.recentDays || []) : []
                readonly property real maxDay: popup.rec ? Math.max(1, ...(popup.rec.recentDays || []).map(d => d.messageCount || 0)) : 1
                RowLayout {
                    required property var modelData
                    required property int index
                    readonly property bool today: index === days.count - 1
                    Layout.fillWidth: true
                    spacing: popup.sp(12)
                    Label { Layout.preferredWidth: popup.sp(60); text: parent.today ? "Today" : modelData.date.slice(5); font.bold: parent.today }
                    Bar { value: (modelData.messageCount || 0) / days.maxDay; fill: parent.today ? Theme.alpha(Theme.accent, 0.8) : Theme.alpha(Theme.text, 0.3) }
                    Label { Layout.preferredWidth: popup.sp(60); horizontalAlignment: Text.AlignRight; text: popup.compact(modelData.messageCount); font.bold: parent.today }
                }
            }

            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.border }
            Section { text: "TOKENS BY MODEL (ALL TIME)" }
            Repeater {
                id: models
                model: {
                    const u = popup.rec ? (popup.rec.modelUsage || {}) : {}
                    const list = Object.keys(u).map(k => ({ name: k, total: (u[k].inputTokens || 0) + (u[k].outputTokens || 0) + (u[k].cacheReadInputTokens || 0) + (u[k].cacheCreationInputTokens || 0) }))
                    list.sort((a, b) => b.total - a.total)
                    return list
                }
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: popup.sp(5)
                    RowLayout {
                        Layout.fillWidth: true
                        Label { text: modelData.name; Layout.fillWidth: true; elide: Text.ElideRight }
                        Label { text: popup.compact(modelData.total); font.bold: true }
                    }
                    Bar { value: models.count ? modelData.total / Math.max(1, models.model[0].total) : 0; fill: Theme.alpha(Theme.text, 0.3) }
                }
            }
        }
    }
}
