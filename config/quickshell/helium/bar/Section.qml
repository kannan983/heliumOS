// Small-caps section label inside a drop-down.
import QtQuick
import ".."

Text {
    property real s: 1
    color: Theme.dim
    font.family: Theme.fontFamily
    font.pixelSize: Math.round(11 * s)
    font.bold: true
    font.letterSpacing: 1
}
