// A Tabler icon by name, from Noctalia's icon font.
import QtQuick
import ".."

Text {
    property string name
    property real size: 18
    text: Theme.glyph(name)
    font.family: Theme.iconFamily
    font.pixelSize: size
    color: Theme.text
    verticalAlignment: Text.AlignVCenter
}
