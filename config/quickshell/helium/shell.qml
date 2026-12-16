//@ pragma IconTheme Papirus-Dark
//@ pragma UseQApplication
// helium: the top bar (Quickshell, next to Noctalia). The orb runs as its own process from
// orb-shell.qml (helium-orb start|stop|restart), so neither can make the other drop frames.
//   bar/     top bar on every monitor (Noctalia keeps notifications, lock, launcher, OSD)
import QtQuick
import Quickshell
import "bar"

ShellRoot {
    // No live reload on file save: reloading while running crashed Quickshell twice
    // (2026-10-03, the second time right before a Hyprland crash). Restart instead:
    //   pkill -x qs; qs -c helium -d
    settings.watchFiles: false

    Variants {
        model: Quickshell.screens
        delegate: Scope {
            required property var modelData
            Bar { screen: modelData }
            ModeFlash { screen: modelData }   // mode switch sweep (only exists while it plays)
            ClickCatcher { screen: modelData } // closes an open drop-down on a click elsewhere
        }
    }
    WindowSwitcher {}   // Super + knob (one, on the focused screen)
    Omalist {}          // tasks & notes per mode (Super+Shift+T)
    SharePicker {}      // screen-share picker (helium-share-pick, via the portal)
}
