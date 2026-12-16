pragma Singleton
// Shim for Omarchy's qs.Commons Color, following our Theme (and so the Noctalia/Aether theme).
import QtQuick
import Quickshell
import ".."

Singleton {
    readonly property color foreground: Theme.text
    readonly property color background: Theme.surface
    readonly property color accent: Theme.accent
    readonly property QtObject popups: QtObject { readonly property color background: Theme.surface }
}
