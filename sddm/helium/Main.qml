// Omarchy-style login: black, ASCII name, one password box, orange focus line.
// Tab (or a click on the session name) cycles sessions. Logs in as the last user.
import QtQuick 2.0
import SddmComponents 2.0

Rectangle {
  id: root
  color: "#000000"

  property color fg: "#e6e6e6"
  property color dim: "#6b6b6b"
  property color accent: "#ff9f1c"
  property color fail: "#ff5555"
  property string mono: "JetBrains Mono"

  property string user: userModel.lastUser || userModel.data(userModel.index(0, 0), Qt.UserRole + 1)
  property int session: sessionModel.lastIndex
  property bool failed: false

  function sessionName(i) {
    return sessionModel.data(sessionModel.index(i, 0), Qt.UserRole + 4) || ""
  }

  Connections {
    target: sddm
    function onLoginFailed() { root.failed = true; password.text = ""; password.focus = true }
    function onLoginSucceeded() { root.failed = false }
  }

  Column {
    anchors.centerIn: parent
    spacing: 48

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      text: "   \u2584\u2588   \u2584\u2588\u2584    \u2584\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588 \u2588\u2588\u2588\u2584\u2584\u2584\u2584   \u2588\u2588\u2588\u2584\u2584\u2584\u2584      \u2584\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588 \u2588\u2588\u2588\u2584\u2584\u2584\u2584\n  \u2588\u2588\u2588 \u2584\u2588\u2588\u2588\u2580   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588\u2580\u2580\u2580\u2588\u2588\u2584 \u2588\u2588\u2588\u2580\u2580\u2580\u2588\u2588\u2584   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588\u2580\u2580\u2580\u2588\u2588\u2584\n  \u2588\u2588\u2588\u2590\u2588\u2588\u2580     \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588\n \u2584\u2588\u2588\u2588\u2588\u2588\u2580      \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588\n\u2580\u2580\u2588\u2588\u2588\u2588\u2588\u2584    \u2580\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2580\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588\n  \u2588\u2588\u2588\u2590\u2588\u2588\u2584     \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588\n  \u2588\u2588\u2588 \u2580\u2588\u2588\u2588\u2584   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588   \u2588\u2588\u2588    \u2588\u2588\u2588 \u2588\u2588\u2588   \u2588\u2588\u2588\n  \u2588\u2588\u2588   \u2580\u2588\u2580   \u2588\u2588\u2588    \u2588\u2580   \u2580\u2588   \u2588\u2580   \u2580\u2588   \u2588\u2580    \u2588\u2588\u2588    \u2588\u2580   \u2580\u2588   \u2588\u2580\n  \u2580"
      font.family: root.mono
      font.pixelSize: 16
      lineHeight: 1.0
      color: root.fg
      opacity: 0.9
    }

    Rectangle {
      anchors.horizontalCenter: parent.horizontalCenter
      width: 380; height: 50; radius: 10
      color: "#0d0d0d"
      border.width: 1
      border.color: root.failed ? root.fail : password.activeFocus ? root.accent : "#2a2a2a"

      TextInput {
        id: password
        anchors.fill: parent
        anchors.leftMargin: 20; anchors.rightMargin: 20
        verticalAlignment: TextInput.AlignVCenter
        echoMode: TextInput.Password
        passwordCharacter: "•"
        font.family: root.mono
        font.pixelSize: 20
        font.letterSpacing: 4
        color: root.fg
        selectionColor: root.accent
        clip: true
        focus: true
        onTextChanged: root.failed = false
        Keys.onPressed: function(event) {
          if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            sddm.login(root.user, password.text, root.session)
            event.accepted = true
          } else if (event.key === Qt.Key_Tab) {
            root.session = (root.session + 1) % sessionModel.rowCount()
            event.accepted = true
          }
        }
      }

      Text {
        anchors.left: parent.left; anchors.leftMargin: 20
        anchors.verticalCenter: parent.verticalCenter
        visible: password.text.length === 0
        text: root.failed ? "wrong password" : root.user
        font.family: root.mono
        font.pixelSize: 16
        color: root.failed ? root.fail : root.dim
      }
    }
  }

  Text {
    anchors.bottom: parent.bottom; anchors.bottomMargin: 32
    anchors.horizontalCenter: parent.horizontalCenter
    text: root.sessionName(root.session) + "   ·   tab to switch"
    font.family: root.mono
    font.pixelSize: 14
    color: root.dim
    MouseArea {
      anchors.fill: parent
      onClicked: root.session = (root.session + 1) % sessionModel.rowCount()
    }
  }

  Component.onCompleted: password.forceActiveFocus()
}
