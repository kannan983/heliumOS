pragma Singleton
// Look of the bar, following the theme you set (Noctalia / Aether): colors come from
// ~/.cache/noctalia/orb-colors.json, written by the Noctalia user template
// ~/.config/noctalia/templates/orb.json on every theme change (watched, so it's live).
// Status colors (good / warn / bad) stay fixed because they carry meaning.
// Icons: Noctalia's Tabler font, e.g. Theme.glyph("bell").
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: theme

    // theme roles (defaults until the file is read)
    property color primary: "#7a73d6"
    property color primaryText: "#0d1102"
    property color surface: "#0d0d0d"
    property color surfaceText: "#e6e6e6"
    property color surfaceTextDim: "#b0b0b0"
    property color outline: "#676963"
    property color error: "#ff5555"

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }

    readonly property color bg: surface                         // bar: one solid strip, no translucency
    readonly property color capsule: "transparent"               // widgets sit flat on the bar
    readonly property color capsuleHover: alpha(surfaceText, 0.10)
    readonly property color text: surfaceText
    readonly property color dim: outline
    readonly property color accent: primary
    readonly property color accentText: primaryText
    readonly property color border: alpha(surfaceText, 0.12)
    readonly property color popupBg: surface

    readonly property color good: "#4eba65"     // status: fine
    readonly property color warn: "#ff9f1c"     // status: over half
    readonly property color bad: "#ff5555"      // status: near the limit (fixed: some themes make "error" purple)

    readonly property string fontFamily: "Inter"
    readonly property string iconFamily: iconFont.name

    // per monitor: the external monitor gets the big bar, the laptop a smaller one (like Noctalia's 1.25 / 1.05)
    function scaleFor(screen) { return screen && (screen.name === "eDP-1" || screen.name === "PHONE") ? 0.95 * (screen.width || 1440) / 1440 : 1.15 }   // bar + panels size; laptop keeps its physical size at any Hyprland scale (0.95 at 1.33 = 1440 wide; devicePixelRatio is rounded, not usable)

    FileView {
        path: Quickshell.env("HOME") + "/.cache/noctalia/orb-colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const c = JSON.parse(text())
                if (c.primary) theme.primary = c.primary
                if (c.on_primary) theme.primaryText = c.on_primary
                if (c.surface) theme.surface = c.surface
                if (c.on_surface) theme.surfaceText = c.on_surface
                if (c.on_surface_variant) theme.surfaceTextDim = c.on_surface_variant
                if (c.outline) theme.outline = c.outline
                if (c.error) theme.error = c.error
            } catch (e) {}
        }
    }

    FontLoader { id: iconFont; source: "file:///usr/share/noctalia/assets/fonts/noctalia-tabler.ttf" }

    property var glyphs: ({})
    FileView {
        path: "/usr/share/noctalia/assets/fonts/tabler.json"
        onLoaded: {
            const raw = JSON.parse(text())
            const map = {}
            for (const k in raw) map[k] = String.fromCodePoint(parseInt(raw[k].codepoint.slice(2), 16))
            theme.glyphs = map
        }
    }
    function glyph(name) { return glyphs[name] || "" }
}
