pragma Singleton
// qs -c helium ipc call bar toggle calendar|worldclock  -> opens it on the focused monitor's bar
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: ipc
    signal toggled(string name)
    IpcHandler {
        target: "bar"
        function toggle(name: string): void { ipc.toggled(name) }
    }
}
