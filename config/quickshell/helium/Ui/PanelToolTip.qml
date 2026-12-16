// Shim for Omarchy's qs.Ui PanelToolTip (a styled ToolTip), on our Theme.
import QtQuick
import QtQuick.Controls
import qs.Commons
import ".."

ToolTip {
    id: root
    property string fontFamily: Style.font.family
    property real fontSize: Style.font.bodySmall
    delay: 400
    padding: 0
    background: Rectangle { color: Theme.popupBg; border.color: Theme.border; radius: Style.cornerRadius }
    contentItem: Text {
        textFormat: Text.PlainText
        text: root.text
        color: Color.foreground
        font.family: root.fontFamily
        font.pixelSize: root.fontSize
        leftPadding: Style.spacing.controlPaddingX; rightPadding: Style.spacing.controlPaddingX
        topPadding: Style.spacing.controlPaddingY; bottomPadding: Style.spacing.controlPaddingY
    }
}
