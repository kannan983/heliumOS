pragma Singleton
// Small bar preferences, saved in bar.json (shared by the bars on both monitors).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    property alias clockFormat: cfg.clockFormat
    property alias weekStartDay: cfg.weekStartDay        // calendar: "monday" / "sunday" / "" = locale
    property alias birthYear: cfg.birthYear              // calendar LIFE bar (0 = hidden)
    property alias lifeExpectancy: cfg.lifeExpectancy
    property alias hour24: cfg.hour24                    // time button + world clock: right click toggles 12/24 h
    function timeFormat() { return cfg.hour24 ? "HH:mm" : "h:mm AP" }

    FileView {
        path: Quickshell.shellDir + "/bar.json"
        blockLoading: true
        onAdapterUpdated: writeAdapter()
        onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter() }
        JsonAdapter {
            id: cfg
            property int clockFormat: 0
            property string weekStartDay: "monday"
            property int birthYear: 0
            property int lifeExpectancy: 90
            property bool hour24: false
        }
    }
}
