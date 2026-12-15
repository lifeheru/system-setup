// Files.qml  -  the file manager's small piece of shared state.
//
// The window (FilesWindow.qml) draws, this remembers the one folder it is
// looking at and whether it is open. Because it's a singleton, the control
// center can open the file manager with the pointer, and the keybind can do it
// with `qs ipc call files toggle`; both go through the same two functions.
//
// The last folder is remembered in settings.json, so Super+E opens where you
// left off. If that folder has since been deleted the window shows the error
// and Home is one click away in the sidebar.

pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property string home: {
        const value = Quickshell.env("HOME")
        return value && value.length > 0 ? value : "/"
    }

    property bool opened: false
    property string path: root.home

    // Restore the saved folder only on the first open, not on shell startup:
    // no point reading a folder nobody asked for yet.
    property bool restored: false

    // "~", "~/Pictures", "/" and paths with a trailing slash all become the
    // same clean path. Everything else (spaces, unicode) is left alone.
    function normalize(value) {
        let p = value
        if (!p) return root.home
        if (p === "~") p = root.home
        else if (p.indexOf("~/") === 0) p = root.home + p.slice(1)
        p = p.replace(/\/+$/, "")
        return p === "" ? "/" : p
    }

    function open(at) {
        if (!root.restored) {
            root.restored = true
            if (!at) {
                const saved = Settings.get("filesPath", "")
                if (saved) root.path = root.normalize(saved)
            }
        }
        if (at) root.path = root.normalize(at)
        root.opened = true
    }

    function close() {
        root.opened = false
        if (Settings.ready) Settings.set("filesPath", root.path)
    }

    function toggle() {
        if (root.opened) root.close()
        else root.open()
    }
}
