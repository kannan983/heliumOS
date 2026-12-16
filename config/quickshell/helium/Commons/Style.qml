pragma Singleton
// Shim for Omarchy's qs.Commons Style, so Omarchy QML (elsewhen's globe) runs unchanged on
// our Theme. Only what that code uses; Omarchy's base body size is 12 px, ours 14, hence k.
import QtQuick
import Quickshell
import ".."

Singleton {
    id: style
    readonly property real k: 1.15
    function spaceReal(px) { const n = Number(px); return isFinite(n) && n > 0 ? n * k : 0 }
    function space(px) { const n = spaceReal(px); return n <= 0 ? 0 : Math.max(1, Math.round(n)) }
    readonly property int cornerRadius: 8
    readonly property QtObject font: QtObject {
        readonly property string family: Theme.fontFamily
        readonly property int caption: 11
        readonly property int bodySmall: 12
        readonly property int body: 14
        readonly property int subtitle: 15
        readonly property int title: 16
        readonly property int heading: 18
        readonly property int display: 26
        readonly property int displayLarge: 32
        readonly property int icon: 16
    }
    // Omarchy's state colours with its default tokens (every state = the foreground) and alphas
    function hoverStateColor(fg) { return fg || Color.foreground }
    function selectedStateColor(fg) { return fg || Color.foreground }
    function alphaOf(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function hoverFillFor(fg) { return alphaOf(hoverStateColor(fg), 0.08) }
    function focusFillFor(fg) { return alphaOf(hoverStateColor(fg), 0.08) }
    function normalBorderFor(fg) { return alphaOf(fg || Color.foreground, 0.4) }
    readonly property QtObject spacing: QtObject {
        readonly property int popupRowHeight: style.space(28)
        readonly property int controlPaddingX: style.space(8)
        readonly property int inputPaddingY: style.space(4)
        readonly property int hairline: 1
        readonly property int sm: 4
        readonly property int controlPaddingY: style.space(4)
    }
}
