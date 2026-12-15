// FileModel.qml  -  the contents of one folder.
//
// A folder is read by tools/files.py, which prints JSON with exact names (so
// spaces, tabs and unicode are safe). Hiding dot-files and sorting happen here,
// in one binding, so the window never has to think about it.
//
//   FileModel { path: "/home/you"; showHidden: false; sortKey: "name" }
//
// `entries` is what the list shows. `raw` also contains hidden files, which is
// useful when checking whether a rename target already exists.

import Quickshell
import Quickshell.Io
import QtQuick

QtObject {
    id: root

    property string path: ""
    property bool showHidden: false
    property string sortKey: "name"        // "name" | "size" | "modified"
    property bool sortAsc: true

    property var raw: []
    property bool loading: false
    property bool ready: false
    property string error: ""

    // Emitted after a folder has been read successfully, so the window can put
    // the selection back on a renamed file (or a newly created folder).
    signal reloaded()

    readonly property string script:
        Quickshell.env("HOME") + "/.config/quickshell/tools/files.py"

    // Folders always come first. The sort key applies inside the two groups.
    readonly property var entries: {
        let list = root.raw
        if (!root.showHidden)
            list = list.filter(entry => entry.name.charAt(0) !== ".")

        const key = root.sortKey
        const ascending = root.sortAsc
        list = list.slice()
        list.sort((a, b) => {
            const aDir = a.type === "dir"
            const bDir = b.type === "dir"
            if (aDir !== bDir) return aDir ? -1 : 1

            let order = 0
            if (key === "size") order = a.size - b.size
            else if (key === "modified") order = a.mtime - b.mtime
            else order = a.name.localeCompare(b.name)

            if (order === 0) order = a.name.localeCompare(b.name)
            return ascending ? order : -order
        })
        return list
    }

    onPathChanged: reload()

    function reload() {
        if (root.path === "") return
        root.loading = true
        root.error = ""

        // Setting `command` on a running Process is not allowed; stop it first.
        // A fast second request (click two folders quickly) simply replaces
        // the first one with the folder you actually want.
        lister.running = false
        lister.command = ["python3", root.script, "list", root.path]
        lister.running = true
    }

    property Process lister: Process {
        id: lister

        stdout: StdioCollector { id: output }
        stderr: StdioCollector { id: errors }

        onExited: (code) => {
            root.loading = false

            if (code === 0) {
                try {
                    const parsed = JSON.parse(output.text)
                    root.raw = Array.isArray(parsed) ? parsed : []
                    root.ready = true
                    root.error = ""
                    root.reloaded()
                } catch (failure) {
                    root.raw = []
                    root.error = "Could not read this folder"
                }
            } else {
                root.raw = []
                root.error = errors.text.trim() || "Could not open this folder"
            }
        }
    }
}
