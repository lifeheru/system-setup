// Recorder.qml  -  screen recording state, shared by the whole shell.
//
// Singleton: any file can read `Recorder.phase`, call `Recorder.toggle()`, etc.
// The actual recording is done by tools/record.sh (wf-recorder).
//
// The recording runs completely DETACHED from Quickshell. So restarting the
// island (tools/restart.sh) never stops a recording, and when the shell comes
// back it finds the recording still going and picks the timer up again.
//
// phase:  "idle"       nothing happening
//         "starting"   full-screen recording is warming up (a second or two)
//         "selecting"  waiting for you to drag a region on screen
//         "recording"  recording; `elapsed` counts seconds
//         "stopping"   stop requested, the file is being finished

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    property string phase: "idle"
    property int elapsed: 0              // seconds
    property string mode: "screen"       // "screen" or "region"
    property bool audio: false           // also record what's playing
    property bool toolsMissing: false    // wf-recorder (or slurp) not installed

    readonly property bool active: phase !== "idle"

    // 83 seconds -> "01:23";  3700 -> "1:01:40"
    readonly property string elapsedText: {
        const h = Math.floor(elapsed / 3600)
        const m = Math.floor((elapsed % 3600) / 60)
        const s = elapsed % 60
        const mm = (m < 10 ? "0" : "") + m
        const ss = (s < 10 ? "0" : "") + s
        return h > 0 ? h + ":" + mm + ":" + ss : mm + ":" + ss
    }

    readonly property string script:
        Quickshell.env("HOME") + "/.config/quickshell/tools/record.sh"

    property double startedAt: 0

    function start() {
        if (phase !== "idle") return
        root.startedAt = Date.now()
        root.elapsed = 0
        // Corrected by the first status check a second later.
        root.phase = (root.mode === "region") ? "selecting" : "starting"
        Quickshell.execDetached(["sh", root.script, "start", root.mode,
                                 root.audio ? "audio" : "noaudio"])
    }

    function stop() {
        if (phase === "idle" || phase === "stopping") return
        root.phase = "stopping"
        Quickshell.execDetached(["sh", root.script, "stop"])
    }

    function toggle() {
        if (phase === "idle") start()
        else stop()
    }

    // Is wf-recorder / slurp installed? (Called when the panel opens.)
    function check() { toolCheck.running = true }

    Process {
        id: toolCheck
        command: ["sh", "-c",
            'command -v wf-recorder >/dev/null 2>&1 && { [ "$1" != region ] || command -v slurp >/dev/null 2>&1; }',
            "sh", root.mode]
        onExited: (code) => { root.toolsMissing = (code !== 0) }
    }

    // ---- Keeping in sync with reality -------------------------------------
    // Once a second, while anything is going on, ask the system:
    //   a number  -> wf-recorder is running, that many seconds so far
    //   selecting -> slurp is on screen waiting for you
    //   none      -> neither is running
    Process {
        id: status
        command: ["sh", "-c",
            'if pgrep -x wf-recorder >/dev/null; then ' +
            '  t=$(ps -o etimes= -C wf-recorder | head -n 1 | tr -d " "); echo "${t:-0}"; ' +
            'elif pgrep -x slurp >/dev/null; then echo selecting; ' +
            'else echo none; fi']
        stdout: StdioCollector {
            onStreamFinished: root.apply(this.text.trim())
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.phase !== "idle"
        onTriggered: status.running = true
    }

    function apply(token) {
        if (token === "none") {
            // Give a freshly started recorder a moment to appear.
            if (phase !== "idle" && phase !== "stopping" && Date.now() - startedAt < 2500) return
            phase = "idle"
            elapsed = 0
        } else if (token === "selecting") {
            if (phase !== "stopping") phase = "selecting"
        } else {
            const seconds = parseInt(token)
            if (isNaN(seconds)) return
            elapsed = seconds
            if (phase !== "stopping") phase = "recording"
        }
    }

    // When the shell starts, check whether a recording is already running.
    Component.onCompleted: status.running = true
}
