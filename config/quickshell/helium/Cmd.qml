pragma Singleton
// Fire-and-forget commands. noctalia("panel-toggle", "launcher") = `noctalia msg panel-toggle launcher`.
import QtQuick
import Quickshell

Singleton {
    function noctalia(...args) { Quickshell.execDetached(["noctalia", "msg", ...args]) }
    function sh(cmd) { Quickshell.execDetached(["sh", "-c", cmd]) }
}
