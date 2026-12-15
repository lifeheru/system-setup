// Screens.qml  -  which monitor the island lives on.
//
// Three ways to choose (all remembered between restarts):
//   ""        the laptop's own screen (eDP-...), or the first screen found
//   "follow"  the island moves to whichever monitor your pointer / focus is on
//   "HDMI-A-1" (any monitor name)   stay on that monitor
//
// Find your monitor names with:   hyprctl monitors
//
// If the chosen monitor is unplugged the island goes back to the laptop screen
// by itself, and returns when the monitor is plugged in again.

pragma Singleton

import Quickshell
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    // The choice described above. Loaded from Settings once it has been read.
    property string choice: ""

    readonly property bool following: choice === "follow"

    // The screen the island should be on right now (a ShellScreen).
    readonly property var current: resolve()

    function resolve() {
        const list = Quickshell.screens
        if (list.length === 0) return null

        let wanted = root.choice
        if (wanted === "follow")
            wanted = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""

        for (let i = 0; i < list.length; i++)
            if (list[i].name === wanted) return list[i]

        // Default: the built-in laptop panel, else whatever comes first.
        for (let j = 0; j < list.length; j++)
            if (list[j].name.indexOf("eDP") === 0) return list[j]
        return list[0]
    }

    function choose(name) {
        root.choice = name
        Settings.set("screen", name)
    }

    // Send the island to the next monitor (a fixed one, not "follow").
    function next() {
        const list = Quickshell.screens
        if (list.length < 2) return
        let at = 0
        for (let i = 0; i < list.length; i++)
            if (current && list[i].name === current.name) at = i
        choose(list[(at + 1) % list.length].name)
    }

    function previous() {
        const list = Quickshell.screens
        if (list.length < 2) return
        let at = 0
        for (let i = 0; i < list.length; i++)
            if (current && list[i].name === current.name) at = i
        choose(list[(at + list.length - 1) % list.length].name)
    }

    Connections {
        target: Settings
        function onLoaded() { root.choice = Settings.get("screen", "") }
    }
}
