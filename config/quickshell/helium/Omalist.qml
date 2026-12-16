// Omalist (port of github.com/kannan983/omalist to this bar): tasks & notes popup, one list per
// mode (Office/DevOps/Hacking), the mode shown on top. Files: ~/.local/share/omalist/<mode>/
// tasks.json (plain array) and notes.md, so they are easy to read, edit or back up.
// Open: Super+Shift+T, the bar's checklist icon, or  helium-qs omalist toggle tasks|notes
// Keys - Tasks: Enter add (or toggle the selected one), Up/Down select, Del remove,
// Ctrl+L clear finished. Both: Tab switch tab, Esc close (clears input/selection first).
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland

Scope {
    id: root

    property bool opened: false
    property string tab: "tasks"
    property var tasks: []
    property int selected: -1
    property bool notesDirty: false

    // switched by hand (not bound to Mode) so typed notes are saved to the old mode first
    property string dir: ""
    Component.onCompleted: dir = dirFor(Mode.name)
    function dirFor(m) { return Quickshell.env("HOME") + "/.local/share/omalist/" + m }
    Connections {
        target: Mode
        function onNameChanged() { root.saveNotesNow(); root.selected = -1; root.dir = root.dirFor(Mode.name) }
    }
    onDirChanged: mkdir.running = true

    readonly property var openTasks: tasks.filter(t => !t.done)
    readonly property var doneTasks: tasks.filter(t => t.done)
    // open tasks first (newest on top), finished ones sink to the bottom
    readonly property var visibleTasks: openTasks.concat(doneTasks)

    readonly property real s: Theme.scaleFor(panel.screen)
    readonly property real rowHeight: Math.round(34 * s)

    IpcHandler {
        target: "omalist"
        function toggle(tab: string): void { root.opened ? root.close() : root.open(tab) }
        function open(tab: string): void { root.open(tab) }
    }

    function open(t) {
        if (t === "tasks" || t === "notes") tab = t
        opened = true
        selected = -1
        taskInput.text = ""
        Qt.callLater(focusTab)
    }
    function close() {
        saveNotesNow()
        opened = false
    }
    function focusTab() {
        if (tab === "notes") notesEdit.forceActiveFocus()
        else taskInput.forceActiveFocus()
    }
    function switchTab() {
        saveNotesNow()
        tab = tab === "tasks" ? "notes" : "tasks"
        Qt.callLater(focusTab)
    }

    // ---- Tasks ----
    function loadTasks(text) {
        let list = []
        try { list = JSON.parse(text || "[]") } catch (e) { list = [] }
        tasks = Array.isArray(list) ? list.filter(t => t && t.title) : []
        if (selected >= visibleTasks.length) selected = visibleTasks.length - 1
    }
    function saveTasks(next) {
        tasks = next
        tasksFile.setText(JSON.stringify(next, null, 2) + "\n")
    }
    function addTask(title) {
        title = String(title || "").trim()
        if (!title) return
        saveTasks([{ id: Date.now().toString(36), title: title, done: false, created: new Date().toISOString() }].concat(tasks))
    }
    function toggleTask(id) {
        saveTasks(tasks.map(t => {
            if (t.id !== id) return t
            const copy = Object.assign({}, t)
            copy.done = !t.done
            copy.completed = copy.done ? new Date().toISOString() : undefined
            return copy
        }))
    }
    function removeTask(id) {
        saveTasks(tasks.filter(t => t.id !== id))
        if (selected >= visibleTasks.length) selected = visibleTasks.length - 1
    }
    function clearDone() {
        saveTasks(openTasks)
        selected = -1
    }
    function selectedId() {
        const t = visibleTasks[selected]
        return t ? t.id : ""
    }
    function moveSelection(delta) {
        const count = visibleTasks.length
        if (count === 0) { selected = -1; return }
        selected = Math.max(-1, Math.min(count - 1, selected + delta))
        if (selected >= 0) taskList.positionViewAtIndex(selected, ListView.Contain)
    }

    // ---- Notes ----
    function saveNotesNow() {
        if (!notesDirty) return
        saveTimer.stop()
        notesDirty = false
        notesFile.setText(notesEdit.text)
    }

    Process { id: mkdir; command: ["mkdir", "-p", root.dir] }

    FileView {
        id: tasksFile
        path: root.dir ? root.dir + "/tasks.json" : ""
        watchChanges: true
        atomicWrites: true
        printErrors: false
        onLoaded: root.loadTasks(text())
        onLoadFailed: root.loadTasks("[]")
        onFileChanged: reload()
    }
    FileView {
        id: notesFile
        path: root.dir ? root.dir + "/notes.md" : ""
        watchChanges: true
        atomicWrites: true
        printErrors: false
        // never clobber what is being typed with our own write coming back
        onLoaded: if (!root.notesDirty && notesEdit.text !== text()) notesEdit.text = text()
        onLoadFailed: if (!root.notesDirty) notesEdit.text = ""
        onFileChanged: reload()
    }
    Timer { id: saveTimer; interval: 600; onTriggered: root.saveNotesNow() }

    // ---- UI ----
    PanelWindow {
        id: panel
        visible: root.opened
        screen: Quickshell.screens.find(q => Hyprland.focusedMonitor && q.name === Hyprland.focusedMonitor.name) ?? null
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.namespace: "omalist"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.45) }
        MouseArea { anchors.fill: parent; onClicked: root.close() }

        Rectangle {
            id: card
            width: Math.min(Math.round(540 * root.s), panel.width - 40)
            height: Math.min(Math.round(520 * root.s), panel.height - 40)
            anchors.centerIn: parent
            radius: Math.round(14 * root.s)
            color: Theme.popupBg
            border.color: Theme.alpha(Qt.color(Mode.current.color), 0.6)
            border.width: Math.max(1, Math.round(2 * root.s))
            MouseArea { anchors.fill: parent }

            Item {
                id: content
                anchors.fill: parent
                anchors.margins: Math.round(20 * root.s)

                // the mode this list belongs to
                Row {
                    id: modeRow
                    anchors.top: parent.top
                    anchors.left: parent.left
                    spacing: Math.round(8 * root.s)
                    Text {
                        text: Theme.glyph(Mode.current.icon)
                        color: Mode.current.color
                        font.family: Theme.iconFamily
                        font.pixelSize: Math.round(18 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        text: Mode.current.label.toUpperCase() + " MODE"
                        color: Mode.current.color
                        font.family: Theme.fontFamily
                        font.pixelSize: Math.round(13 * root.s)
                        font.bold: true
                        font.letterSpacing: Math.round(2 * root.s)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }

                // tabs on the left, counts on the right
                Row {
                    id: header
                    anchors.top: modeRow.bottom
                    anchors.topMargin: Math.round(14 * root.s)
                    anchors.left: parent.left
                    spacing: Math.round(18 * root.s)
                    Repeater {
                        model: [{ key: "tasks", icon: "checklist", label: "Tasks" }, { key: "notes", icon: "notes", label: "Notes" }]
                        Row {
                            id: tabBtn
                            required property var modelData
                            readonly property bool on: root.tab === modelData.key
                            spacing: Math.round(8 * root.s)
                            opacity: on ? 1 : 0.5
                            Text {
                                text: Theme.glyph(tabBtn.modelData.icon)
                                color: tabBtn.on ? Theme.accent : Theme.text
                                font.family: Theme.iconFamily
                                font.pixelSize: Math.round(20 * root.s)
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            Text {
                                text: tabBtn.modelData.label
                                color: tabBtn.on ? Theme.accent : Theme.text
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(20 * root.s)
                                font.bold: tabBtn.on
                                anchors.verticalCenter: parent.verticalCenter
                            }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: if (!tabBtn.on) root.switchTab() }
                        }
                    }
                }
                Text {
                    anchors.right: parent.right
                    anchors.verticalCenter: header.verticalCenter
                    text: root.tab === "tasks" ? root.openTasks.length + " open · " + root.doneTasks.length + " done"
                                               : (root.notesDirty ? "saving…" : "saved")
                    color: Theme.dim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(12 * root.s)
                }

                // ---- Tasks tab ----
                Item {
                    visible: root.tab === "tasks"
                    anchors { top: header.bottom; topMargin: Math.round(14 * root.s); left: parent.left; right: parent.right; bottom: footer.top; bottomMargin: Math.round(10 * root.s) }

                    Rectangle {
                        id: inputBox
                        anchors { top: parent.top; left: parent.left; right: parent.right }
                        height: root.rowHeight + Math.round(6 * root.s)
                        color: "transparent"
                        radius: Math.round(8 * root.s)
                        border.width: 1
                        border.color: taskInput.activeFocus ? Theme.accent : Theme.alpha(Theme.text, 0.25)

                        TextInput {
                            id: taskInput
                            anchors.fill: parent
                            anchors.leftMargin: Math.round(12 * root.s)
                            anchors.rightMargin: Math.round(12 * root.s)
                            verticalAlignment: TextInput.AlignVCenter
                            color: Theme.text
                            selectionColor: Theme.alpha(Theme.accent, 0.4)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(16 * root.s)
                            clip: true
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: !taskInput.text
                                text: "Add a task…"
                                color: Theme.dim
                                font: taskInput.font
                            }
                            Keys.onPressed: event => {
                                const ctrl = event.modifiers & Qt.ControlModifier
                                if (event.key === Qt.Key_Escape) {
                                    if (taskInput.text) taskInput.text = ""
                                    else if (root.selected >= 0) root.selected = -1
                                    else root.close()
                                } else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) {
                                    root.switchTab()
                                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                    if (taskInput.text.trim()) { root.addTask(taskInput.text); taskInput.text = "" }
                                    else if (root.selected >= 0) root.toggleTask(root.selectedId())
                                } else if (event.key === Qt.Key_Down) {
                                    root.moveSelection(1)
                                } else if (event.key === Qt.Key_Up) {
                                    root.moveSelection(-1)
                                } else if (event.key === Qt.Key_Delete && !taskInput.text && root.selected >= 0) {
                                    root.removeTask(root.selectedId())
                                } else if (ctrl && event.key === Qt.Key_L) {
                                    root.clearDone()
                                } else return
                                event.accepted = true
                            }
                        }
                    }

                    ListView {
                        id: taskList
                        anchors { top: inputBox.bottom; topMargin: Math.round(10 * root.s); left: parent.left; right: parent.right; bottom: parent.bottom }
                        clip: true
                        spacing: Math.round(2 * root.s)
                        boundsBehavior: Flickable.StopAtBounds
                        model: root.visibleTasks

                        delegate: Rectangle {
                            id: row
                            required property var modelData
                            required property int index
                            readonly property bool isSelected: index === root.selected
                            width: taskList.width
                            height: root.rowHeight
                            radius: Math.round(8 * root.s)
                            color: isSelected || rowHover.hovered ? Theme.alpha(Theme.text, 0.08) : "transparent"
                            HoverHandler { id: rowHover }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { root.selected = row.index; root.toggleTask(row.modelData.id); taskInput.forceActiveFocus() }
                            }
                            Text {
                                id: check
                                anchors { left: parent.left; leftMargin: Math.round(12 * root.s); verticalCenter: parent.verticalCenter }
                                text: Theme.glyph(row.modelData.done ? "square-check" : "square")
                                color: row.modelData.done ? Theme.accent : Theme.text
                                font.family: Theme.iconFamily
                                font.pixelSize: Math.round(18 * root.s)
                            }
                            Text {
                                anchors { left: check.right; leftMargin: Math.round(10 * root.s); right: removeBtn.left; rightMargin: Math.round(8 * root.s); verticalCenter: parent.verticalCenter }
                                text: row.modelData.title
                                textFormat: Text.PlainText
                                elide: Text.ElideRight
                                color: Theme.text
                                opacity: row.modelData.done ? 0.45 : 1
                                font.family: Theme.fontFamily
                                font.pixelSize: Math.round(15 * root.s)
                                font.strikeout: row.modelData.done
                            }
                            Text {
                                id: removeBtn
                                anchors { right: parent.right; rightMargin: Math.round(12 * root.s); verticalCenter: parent.verticalCenter }
                                visible: rowHover.hovered || row.isSelected
                                text: Theme.glyph("x")
                                color: removeHover.hovered ? Theme.bad : Theme.text
                                opacity: removeHover.hovered ? 1 : 0.5
                                font.family: Theme.iconFamily
                                font.pixelSize: Math.round(15 * root.s)
                                HoverHandler { id: removeHover }
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -Math.round(6 * root.s)
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.removeTask(row.modelData.id)
                                }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: root.visibleTasks.length === 0
                            text: "Nothing to do. Type above and press Enter."
                            color: Theme.dim
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(14 * root.s)
                        }
                    }
                }

                // ---- Notes tab ----
                Rectangle {
                    visible: root.tab === "notes"
                    anchors { top: header.bottom; topMargin: Math.round(14 * root.s); left: parent.left; right: parent.right; bottom: footer.top; bottomMargin: Math.round(10 * root.s) }
                    color: "transparent"
                    radius: Math.round(8 * root.s)
                    border.width: 1
                    border.color: notesEdit.activeFocus ? Theme.accent : Theme.alpha(Theme.text, 0.25)

                    Flickable {
                        id: notesFlick
                        anchors.fill: parent
                        anchors.margins: Math.round(12 * root.s)
                        clip: true
                        contentWidth: width
                        contentHeight: notesEdit.contentHeight
                        boundsBehavior: Flickable.StopAtBounds
                        function ensureVisible(r) {
                            if (contentY >= r.y) contentY = r.y
                            else if (contentY + height <= r.y + r.height) contentY = r.y + r.height - height
                        }
                        TextEdit {
                            id: notesEdit
                            width: notesFlick.width
                            height: Math.max(notesFlick.height, contentHeight)
                            wrapMode: TextEdit.Wrap
                            textFormat: TextEdit.PlainText
                            color: Theme.text
                            selectionColor: Theme.alpha(Theme.accent, 0.4)
                            font.family: Theme.fontFamily
                            font.pixelSize: Math.round(15 * root.s)
                            onCursorRectangleChanged: notesFlick.ensureVisible(cursorRectangle)
                            onTextChanged: if (activeFocus) { root.notesDirty = true; saveTimer.restart() }
                            Text {
                                visible: !notesEdit.text
                                text: "Scratch notes… saved automatically."
                                color: Theme.dim
                                font: notesEdit.font
                            }
                            Keys.onPressed: event => {
                                if (event.key === Qt.Key_Escape) root.close()
                                else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) root.switchTab()
                                else return
                                event.accepted = true
                            }
                        }
                    }
                }

                Text {
                    id: footer
                    anchors { bottom: parent.bottom; left: parent.left; right: parent.right }
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight
                    text: root.tab === "tasks" ? "Enter add/toggle · ↑↓ select · Del remove · Ctrl+L clear · Tab notes · Esc"
                                               : "Tab tasks · Esc close"
                    color: Theme.dim
                    font.family: Theme.fontFamily
                    font.pixelSize: Math.round(11 * root.s)
                }
            }
        }
    }
}
