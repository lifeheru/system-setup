// Settings.qml  -  remembers your choices between restarts.
//
// Saved in  ~/.local/state/quickshell/settings.json  (a small text file you can
// open and read). Right now it remembers:
//   dark    true / false     light or dark theme
//   screen  "" / "follow" / "HDMI-A-1"    which monitor the island lives on
//
// Use it from anywhere:
//   Settings.get("dark", true)         read (second value = default)
//   Settings.set("screen", "follow")   change and save
//   Settings.setDark(false)            switch theme AND save it

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Singleton {
    id: root

    property var data: ({})
    property bool ready: false
    property bool settingsOpen: false
    signal loaded()

    readonly property string file:
        Quickshell.env("HOME") + "/.local/state/quickshell/settings.json"

    function get(key, fallback) {
        return root.data[key] !== undefined ? root.data[key] : fallback
    }

    function set(key, value) {
        const copy = Object.assign({}, root.data)
        copy[key] = value
        root.data = copy
        save()
    }

    // Theme: apply it now and remember it.
    function setDark(isDark) {
        Theme.dark = isDark
        set("dark", isDark)
    }

    function openSettings() { settingsOpen = true }
    function closeSettings() { settingsOpen = false }

    // Written in the background. Goes to a temp file first, then replaces the
    // real one in one step, so a crash can never leave a half-written file.
    function save() {
        Quickshell.execDetached([
            "sh", "-c",
            'mkdir -p "$(dirname "$1")" && printf "%s" "$2" > "$1.tmp" && mv "$1.tmp" "$1"',
            "sh", root.file, JSON.stringify(root.data)
        ])
    }

    // On startup: read the file (if it exists) and apply the theme.
    Process {
        running: true
        command: ["cat", root.file]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(this.text)
                    if (parsed && typeof parsed === "object") root.data = parsed
                } catch (e) { /* no file yet, or unreadable: keep defaults */ }
                Theme.dark = root.get("dark", true)
                Theme.reducedMotion = root.get("reducedMotion", false)
                root.ready = true
                root.loaded()
            }
        }
    }
}
