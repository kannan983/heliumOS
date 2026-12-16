// Duo drop-down: network (Wi-Fi on/off), volume, mic, per-app volume (APPS: one slider per app that is
// playing, all its streams together; PipeWire remembers each app's level), battery, load, audio output.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Networking
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import ".."

Popup {
    id: popup
    property var duo
    contentWidth: Math.round(380 * s)
    contentHeight: col.implicitHeight + Math.round(36 * s)
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    PwObjectTracker { objects: popup.sinks }
    // microphones (skip virtual sources like Easy Effects)
    readonly property var sources: Pipewire.nodes.values.filter(n => n.audio && !n.isSink && !n.isStream && !/easyeffects/i.test(n.name))
    PwObjectTracker { objects: popup.sources }
    // apps playing sound: their output streams, grouped per app (Teams opens several)
    readonly property var streams: Pipewire.nodes.values.filter(n => n.isStream)
    PwObjectTracker { objects: popup.streams }
    readonly property var apps: {
        const m = {}
        for (const n of streams) {
            const p = n.properties || {}
            if (p["media.class"] !== "Stream/Output/Audio" || !n.audio) continue
            const k = p["application.process.binary"] || p["application.name"] || n.name
            if (!m[k]) m[k] = { key: k, name: (p["application.name"] || k).replace(/ for Linux$/i, ""), icon: p["application.icon-name"] || k, nodes: [] }
            m[k].nodes.push(n)
        }
        return Object.values(m).sort((a, b) => a.name.localeCompare(b.name))
    }
    function hm(sec) { const h = Math.floor(sec / 3600), m = Math.round(sec % 3600 / 60); return h > 0 ? h + " h " + m + " min" : m + " min" }

    ColumnLayout {
        id: col
        width: parent.width
        spacing: Math.round(8 * popup.s)

        Heading {
            s: popup.s
            title: "Status"
            button: Networking.wifiEnabled ? "wifi" : "wifi-off"
            buttonOn: Networking.wifiEnabled
            onButtonClicked: Networking.wifiEnabled = !Networking.wifiEnabled
        }

        ListRow {
            s: popup.s
            icon: popup.duo.net ? "wifi" : popup.duo.wired ? "network" : "wifi-off"
            title: popup.duo.net ? popup.duo.net.name : popup.duo.wired ? "Ethernet" : Networking.wifiEnabled ? "Not connected" : "Wi-Fi off"
            sub: popup.duo.net ? "Signal " + Math.round(popup.duo.signal * 100) + "%" : ""
            onClicked: popup.duo.openWifi()   // full Wi-Fi list
        }

        RowLayout {   // volume
            Layout.fillWidth: true
            spacing: Math.round(10 * popup.s)
            Rectangle {
                implicitWidth: Math.round(30 * popup.s); implicitHeight: implicitWidth; radius: width / 2
                color: mm.containsMouse ? Theme.capsuleHover : "transparent"
                Glyph { anchors.centerIn: parent; name: popup.duo.muted ? "volume-off" : "volume"; size: 17 * popup.s; color: popup.duo.muted ? Theme.bad : Theme.text }
                MouseArea { id: mm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: if (popup.duo.sink && popup.duo.sink.audio) popup.duo.sink.audio.muted = !popup.duo.sink.audio.muted }
            }
            Slider {
                Layout.fillWidth: true; s: popup.s
                max: 1.5
                value: popup.duo.vol
                onMoved: v => { const n = popup.duo.sink; if (n && n.audio) { n.audio.muted = false; n.audio.volume = v } }
            }
            Text {
                Layout.preferredWidth: Math.round(40 * popup.s); horizontalAlignment: Text.AlignRight
                text: Math.round(popup.duo.vol * 100) + "%"
                color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
            }
        }

        RowLayout {   // microphone
            visible: !!Pipewire.defaultAudioSource
            Layout.fillWidth: true
            spacing: Math.round(10 * popup.s)
            readonly property var src: Pipewire.defaultAudioSource
            readonly property bool off: !!(src && src.audio && src.audio.muted)
            PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
            Rectangle {
                implicitWidth: Math.round(30 * popup.s); implicitHeight: implicitWidth; radius: width / 2
                color: micm.containsMouse ? Theme.capsuleHover : "transparent"
                Glyph { anchors.centerIn: parent; name: parent.parent.off ? "microphone-off" : "microphone"; size: 17 * popup.s; color: parent.parent.off ? Theme.bad : Theme.text }
                MouseArea { id: micm; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { const n = parent.parent.src; if (n && n.audio) n.audio.muted = !n.audio.muted } }
            }
            Slider {
                Layout.fillWidth: true; s: popup.s
                value: parent.src && parent.src.audio ? parent.src.audio.volume : 0
                onMoved: v => { const n = parent.src; if (n && n.audio) { n.audio.muted = false; n.audio.volume = v } }
            }
            Text {
                Layout.preferredWidth: Math.round(40 * popup.s); horizontalAlignment: Text.AlignRight
                text: parent.src && parent.src.audio ? Math.round(parent.src.audio.volume * 100) + "%" : "–"
                color: Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
            }
        }

        Section { s: popup.s; text: "APPS"; visible: popup.apps.length > 0; Layout.topMargin: Math.round(4 * popup.s) }
        Repeater {   // per-app volume
            model: popup.apps
            RowLayout {
                id: app
                required property var modelData
                readonly property var lead: modelData.nodes[0]
                readonly property real vol: lead && lead.audio ? lead.audio.volume : 0
                readonly property bool off: modelData.nodes.every(n => n.audio && n.audio.muted)
                Layout.fillWidth: true
                spacing: Math.round(10 * popup.s)
                IconImage {
                    implicitSize: Math.round(22 * popup.s)
                    source: Quickshell.iconPath(app.modelData.icon, "audio-x-generic")
                    opacity: app.off ? 0.4 : 1
                }
                Text {
                    Layout.preferredWidth: Math.round(64 * popup.s)
                    text: app.modelData.name; elide: Text.ElideRight
                    color: app.off ? Theme.dim : Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
                }
                Slider {
                    Layout.fillWidth: true; s: popup.s
                    max: 1.5
                    value: app.vol
                    onMoved: v => { for (const n of app.modelData.nodes) if (n.audio) { n.audio.muted = false; n.audio.volume = v } }
                }
                Text {
                    Layout.preferredWidth: Math.round(40 * popup.s); horizontalAlignment: Text.AlignRight
                    text: app.off ? "muted" : Math.round(app.vol * 100) + "%"
                    color: app.off ? Theme.bad : Theme.text; font.family: Theme.fontFamily; font.pixelSize: Math.round(12 * popup.s)
                }
                Rectangle {
                    implicitWidth: Math.round(26 * popup.s); implicitHeight: implicitWidth; radius: width / 2
                    color: am.containsMouse ? Theme.capsuleHover : "transparent"
                    Glyph { anchors.centerIn: parent; name: app.off ? "volume-off" : "volume"; size: 15 * popup.s; color: app.off ? Theme.bad : Theme.dim }
                    MouseArea { id: am; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { const m = !app.off; for (const n of app.modelData.nodes) if (n.audio) n.audio.muted = m } }
                }
            }
        }

        ListRow {
            visible: popup.duo.hasBattery
            s: popup.s
            icon: popup.duo.charging ? "battery-charging" : "battery"
            title: "Battery " + Math.round(popup.duo.pct * 100) + "%"
            sub: !popup.duo.dev ? "" : popup.duo.charging ? "Charging" + (popup.duo.dev.timeToFull > 0 ? " · full in " + popup.hm(popup.duo.dev.timeToFull) : "")
                : popup.duo.plugged ? "Plugged in"
                : "On battery" + (popup.duo.dev.timeToEmpty > 0 ? " · " + popup.hm(popup.duo.dev.timeToEmpty) + " left" : "")
            onClicked: popup.duo.openBattery()   // time left, health, power profile
        }

        ListRow {   // what the ring shows while plugged in
            visible: popup.duo.plugged
            s: popup.s
            icon: "cpu"
            title: "Load"
            sub: "CPU " + Math.round(popup.duo.cpuAvg * 100) + "% · RAM " + Math.round(SysStats.ram * 100) + "%"
            note: popup.duo.loadShown ? "high" : "fine"
        }

        Section { s: popup.s; text: "AUDIO OUTPUT"; visible: popup.sinks.length > 1 }
        Repeater {
            model: popup.sinks.length > 1 ? popup.sinks : []
            ListRow {
                required property var modelData
                s: popup.s
                icon: /headphone|headset|bluez/i.test(modelData.name + " " + modelData.description) ? "headphones" : "device-speaker"
                title: modelData.nickname || modelData.description || modelData.name
                selected: popup.duo.sink && modelData.id === popup.duo.sink.id
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }

        Section { s: popup.s; text: "AUDIO INPUT"; visible: popup.sources.length > 1 }
        Repeater {
            model: popup.sources.length > 1 ? popup.sources : []
            ListRow {
                required property var modelData
                s: popup.s
                icon: /headphone|headset|bluez/i.test(modelData.name + " " + modelData.description) ? "headphones" : "microphone"
                title: modelData.nickname || modelData.description || modelData.name
                selected: !!Pipewire.defaultAudioSource && modelData.id === Pipewire.defaultAudioSource.id
                onClicked: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
    }
}
