pragma Singleton
// AI agents (Claude Code, Codex): usage records + live state.
//   records / peak / session / weekly  from ~/.local/state/helium/agents/*.json (helium-agent-usage)
//   phase: "idle" | "thinking" | "writing" | "blocked"
//     herdr reports each agent live (`herdr agent list`, polled every second, ~free):
//     working + its session file grew in the last 3 s = writing, working + quiet = thinking,
//     blocked = waiting for your answer / permission.
//     Without herdr (agents run elsewhere) it falls back to "a session file changed in 24 s".
//   finished(): fires the moment an agent goes from working / blocked to done or idle,
//     with one chime (sound only here, not per monitor).
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: agents

    // false in the orb's own process (orb-shell.qml): it only needs the usage levels, so it
    // neither polls herdr nor plays the chime (the bar's process does both, once)
    property bool live: true
    property bool chime: true     // the orb process polls too (Geodesic orb) but stays silent

    property var records: []
    property real peak: -1        // highest limit in use 0..1, -1 = no data
    property real session: -1     // highest 5-hour limit
    property real weekly: -1      // highest weekly limit
    property var limits: []       // [{ agent, label, percent }]

    property string phase: "idle"
    readonly property bool working: phase === "thinking" || phase === "writing"
    property bool herdrSeen: false
    property var lastStatus: ({})     // pane id -> status
    property bool fileActive: false   // a session file changed recently (3 s with herdr, 24 s without)

    signal finished()
    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga"   // "" = silent
    function announce() {
        finished()
        if (sound && live && chime) Quickshell.execDetached(["pw-play", sound])
    }
    // helium-qs bar toggle flash   (test the animation + chime)
    Connections { target: BarIpc; function onToggled(name) { if (name === "flash") agents.announce() } }

    // ---- live state from herdr ----
    Process {
        id: herdr
        command: ["herdr", "agent", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                let list
                try { list = JSON.parse(text).result.agents } catch (e) { agents.herdrSeen = false; return }
                agents.herdrSeen = true
                const now = {}
                let busy = false, blocked = false, ended = false
                for (const a of list) {
                    if (a.agent !== "claude" && a.agent !== "codex") continue
                    const st = a.agent_status
                    now[a.pane_id] = st
                    if (st === "working") busy = true
                    if (st === "blocked") blocked = true
                    const was = agents.lastStatus[a.pane_id]
                    if ((was === "working" || was === "blocked") && (st === "done" || st === "idle")) ended = true
                }
                agents.lastStatus = now
                agents.phase = blocked ? "blocked" : busy ? (agents.fileActive ? "writing" : "thinking") : "idle"
                if (ended) agents.announce()
            }
        }
    }
    Timer { interval: 1000; repeat: true; running: agents.live; triggeredOnStart: true; onTriggered: herdr.running = true }

    // ---- writing vs thinking (and the fallback without herdr) ----
    Process {
        id: files
        command: ["sh", "-c", "/usr/bin/find ~/.claude/projects ~/.codex/sessions -name '*.jsonl' -mmin " + (agents.herdrSeen ? "-0.05" : "-0.4") + " -print -quit 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const active = text.trim() !== ""
                if (!agents.herdrSeen) {
                    if (agents.fileActive && !active) agents.announce()
                    agents.phase = active ? "writing" : "idle"
                }
                agents.fileActive = active
            }
        }
    }
    // only polled while something may be happening (or when herdr isn't there)
    Timer { interval: 2000; repeat: true; running: agents.live && (!agents.herdrSeen || agents.phase !== "idle"); onTriggered: files.running = true }

    // ---- usage records ----
    FileView {
        id: claudeUsage
        path: Quickshell.env("HOME") + "/.local/state/helium/agents/claude.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: agents.update()
    }
    FileView {
        id: codexUsage
        path: Quickshell.env("HOME") + "/.local/state/helium/agents/codex.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: agents.update()
    }
    function update() {
        let peak = -1, session = -1, weekly = -1
        const list = [], recs = []
        for (const f of [claudeUsage, codexUsage]) {
            try {
                const rec = JSON.parse(f.text())
                recs.push(rec)
                for (const lim of rec.limits || []) {
                    const p = Number(lim.percent) || 0
                    peak = Math.max(peak, p)
                    if (/5-hour|session/i.test(lim.label)) session = Math.max(session, p)
                    else if (/week|7-day/i.test(lim.label)) weekly = Math.max(weekly, p)
                    list.push({ agent: rec.name, label: lim.label, percent: p })
                }
            } catch (e) {}
        }
        agents.records = recs
        agents.peak = peak
        agents.session = session
        agents.weekly = weekly
        agents.limits = list
    }

    // re-collect now (the panel's refresh button)
    Process { id: collect; command: ["helium-agent-usage", "--force"] }
    function refresh() { collect.running = true }
}
