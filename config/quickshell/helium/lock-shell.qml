// The helium lock screen: its own Quickshell process, started by ~/.local/bin/helium-lock and gone
// after unlocking (so it costs nothing while you work). Wayland ext-session-lock: if this crashes
// the session stays locked; Super+Ctrl+Alt+L (works while locked) starts it again.
// Password via PAM config "kde" (/etc/pam.d/kde, Fedora's KDE lock screen setup).
//   look: LockView.qml per screen - blurred wallpaper in the mode's colours, clock, Jarvis orb
//   after 10 min without input the screens go black and nothing animates; any key/mouse wakes it
//   (no screensaver inside the lock: ttfx plays before it, and effects here cost battery)
// $XDG_RUNTIME_DIR/helium-locked exists while the lock is secure (helium-lock --wait uses it).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Services.Pam

ShellRoot {
    id: root
    settings.watchFiles: false
    Component.onCompleted: { Agents.live = false; Agents.chime = false }

    property string password: ""
    property bool busy: false
    property string message: ""
    property int fails: 0
    property real lastInput: Date.now()
    property real now: Date.now()
    readonly property real idle: (now - lastInput) / 1000
    readonly property bool blank: idle > 600         // black, nothing animates
    function poke() { lastInput = Date.now(); now = lastInput }
    Timer { interval: 1000; repeat: true; running: true; onTriggered: root.now = Date.now() }

    readonly property string flag: Quickshell.env("XDG_RUNTIME_DIR") + "/helium-locked"
    function run(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }

    function submit() {
        if (busy || password === "") return
        busy = true
        message = ""
        pam.start()
    }

    WlSessionLock {
        id: lock
        locked: true
        onSecureChanged: if (secure) root.run("touch '" + root.flag + "'")
        WlSessionLockSurface {
            id: surface
            color: "black"
            LockView {
                anchors.fill: parent
                lockRoot: root
                screen: surface.screen
            }
        }
    }

    PamContext {
        id: pam
        config: "kde"
        onPamMessage: if (responseRequired) respond(root.password)
        onCompleted: result => {
            root.busy = false
            if (result === PamResult.Success) {
                root.password = ""
                root.run("rm -f '" + root.flag + "'")
                lock.locked = false
                quitTimer.start()
            } else {
                root.fails += 1
                root.password = ""
                root.message = root.fails > 2 ? "Wrong password (" + root.fails + " tries)" : "Wrong password"
            }
        }
    }
    Timer { id: quitTimer; interval: 300; onTriggered: Qt.quit() }
}
