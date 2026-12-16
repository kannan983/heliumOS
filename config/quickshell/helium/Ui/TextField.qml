// Shim for Omarchy's qs.Ui TextField: a Qt Quick Controls TextField with our styling.
import QtQuick
import QtQuick.Controls
import qs.Commons

TextField {
    id: field
    property color foreground: Color.foreground
    property color accent: Color.accent
    property bool password: false
    property bool hasCursor: false
    echoMode: password ? TextInput.Password : TextInput.Normal
    font.family: Style.font.family
    font.pixelSize: Style.font.body
    color: foreground
    selectionColor: Qt.rgba(accent.r, accent.g, accent.b, 0.35)
    selectedTextColor: foreground
    placeholderTextColor: Qt.darker(foreground, 1.6)
    leftPadding: Style.spacing.controlPaddingX; rightPadding: Style.spacing.controlPaddingX
    topPadding: Style.spacing.inputPaddingY; bottomPadding: Style.spacing.inputPaddingY
    background: Rectangle {
        radius: Style.cornerRadius
        color: Qt.rgba(field.foreground.r, field.foreground.g, field.foreground.b, field.activeFocus ? 0.12 : 0.06)
        border.color: field.activeFocus ? field.accent : Qt.rgba(field.foreground.r, field.foreground.g, field.foreground.b, 0.15)
    }
}
