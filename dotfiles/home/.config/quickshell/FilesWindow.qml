// FilesWindow.qml  -  the file manager: one card, in the middle of the screen.
//
// Open it with  Super + E  (or the "Files" button in the control center):
//
//   qs ipc call files toggle
//   qs ipc call files open /home/you/Pictures
//   qs ipc call files close
//
// It is a layer-shell overlay, not a normal window: a dimmed backdrop with one
// opaque card. That means it always appears in front of apps, works the same on
// every monitor, and needs no Hyprland float/size rules. The card follows the
// monitor where your focus is when it opens.
//
// WHAT IT DOES (deliberately small):
//   * places and removable USB drives in the sidebar, breadcrumbs, back / forward / up
//   * mount / safely eject USB volumes through UDisks2
//   * folders first, sort by name / size / modified
//   * open with Enter or double click, xdg-open for files
//   * filter the current folder by typing (or press /)
//   * rename, new folder, move to Trash, copy the selected path
//   * hides dot-files by default
//
// Keyboard:
//   Enter open       Backspace up          / or type to search
//   arrows or Ctrl+J/K move                Alt+Left/Right back / forward
//   Ctrl+N new folder   Ctrl+R rename      Ctrl+Shift+R refresh
//   Delete / Ctrl+D Trash                  Ctrl+Shift+C copy path
//   Ctrl+H or . hidden files               Esc clear search, then close
//
// The real reading and trashing is done by tools/files.py; the state (which
// folder, is it open) lives in services/Files.qml.

import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import QtQuick
import "core"
import "files"
import "services"

PanelWindow {
    id: root

    // ---- Shared state ----------------------------------------------------
    readonly property bool opened: Files.opened

    // ---- What the card is showing ---------------------------------------
    property string query: ""
    property int selected: 0
    property bool showHidden: false
    property string sortKey: "name"
    property bool sortAsc: true

    // Back / forward history. Not bound to Files.path on purpose: the handler
    // below appends to it, and a binding would reset it on every navigation.
    property var history: []
    property int historyIndex: 0
    property bool historyJump: false

    // ---- The little sheet (rename / new folder / trash) ------------------
    property string prompt: ""
    property var pendingEntry: null
    property string promptError: ""
    property string selectAfterReload: ""
    property bool resetSelectionOnReload: false

    // ---- Footer ----------------------------------------------------------
    property string notice: ""
    property bool noticeIsError: false
    property real freeBytes: 0

    // Removable filesystems are polled only while the window is open, so a USB
    // plugged in or removed in the background appears without a shell restart.
    property var devices: []
    property var activeDevice: null

    // The monitor is picked when the window opens and kept until it closes,
    // so moving focus to another screen cannot drag the open card along.
    property var targetScreen: null

    readonly property var entries: model.entries
    readonly property var visibleEntries: {
        const needle = root.query.trim().toLowerCase()
        if (needle === "") return root.entries
        return root.entries.filter(entry => entry.name.toLowerCase().indexOf(needle) >= 0)
    }
    readonly property var selectedEntry:
        root.visibleEntries[root.selected] !== undefined ? root.visibleEntries[root.selected] : null

    readonly property string statusText: {
        if (root.notice !== "") return root.notice
        if (model.loading) return "Loading…"
        if (model.error !== "") return model.error

        const count = root.visibleEntries.length
        if (root.query.trim() !== "")
            return count + (count === 1 ? " match" : " matches")

        let text = count + (count === 1 ? " item" : " items")
        if (root.showHidden) text += "  ·  hidden files shown"
        if (root.freeBytes > 0) text += "  ·  " + Format.size(root.freeBytes) + " free"
        return text
    }

    // ---- Geometry --------------------------------------------------------
    readonly property real screenWidth: root.screen ? root.screen.width : 1280
    readonly property real screenHeight: root.screen ? root.screen.height : 800
    readonly property real cardWidth: Math.min(900, root.screenWidth - 96)
    readonly property real cardHeight: Math.min(620, root.screenHeight - 96)
    readonly property real sidebarWidth: Math.min(200, Math.round(root.cardWidth * 0.24))
    readonly property real searchWidth: Math.min(220, Math.round(root.cardWidth * 0.34))
    property string wallpaperSource: ""

    // Same wallpaper backdrop as Settings, so neither overlay turns into a
    // black slab over whatever terminal happens to be focused.
    Process {
        id: readWallpaper
        command: ["sh", "-c", "cat \"$HOME/.config/hypr/.wallpaper\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim()
                if (path.length > 0) root.wallpaperSource = encodeURI("file://" + path)
            }
        }
    }

    // ---- Window ----------------------------------------------------------
    screen: root.targetScreen ? root.targetScreen : Screens.current

    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "files"
    WlrLayershell.keyboardFocus: root.opened
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    // While open, the whole screen is modal (click outside = close). While
    // closed the surface is invisible, so this never blocks anything.
    mask: Region { item: scrim }
    visible: root.opened || scrim.opacity > 0.001

    // ---- Folder model ----------------------------------------------------
    FileModel {
        id: model
        path: Files.path
        showHidden: root.showHidden
        sortKey: root.sortKey
        sortAsc: root.sortAsc
    }

    Connections {
        target: Files

        function onPathChanged() {
            const path = Files.path

            if (root.historyJump) {
                root.historyJump = false
            } else if (root.history.length === 0) {
                root.history = [path]
            } else if (root.history[root.historyIndex] !== path) {
                const next = root.history.slice(0, root.historyIndex + 1)
                next.push(path)
                root.history = next
                root.historyIndex = next.length - 1
            }

            search.text = ""
            root.query = ""
            root.selected = 0
            root.refreshSpace()
            root.resetSelectionOnReload = true
            Qt.callLater(() => list.positionViewAtBeginning())
        }

        function onOpenedChanged() {
            if (!root.opened) {
                deviceTimer.stop()
                // Hand the keyboard back to the list before hiding. Qt
                // remembers the last focused item, so without this a window
                // reopened after a search would start typing into the search
                // field again (and swallow Delete / Ctrl+H).
                search.focus = false
                list.forceActiveFocus()
                root.prompt = ""
                root.promptError = ""
                root.pendingEntry = null
                return
            }

            readWallpaper.running = true
            root.targetScreen = root.screenUnderFocus()
            root.history = [Files.path]
            root.historyIndex = 0
            root.historyJump = false
            search.text = ""
            root.query = ""
            root.selected = 0
            model.reload()
            root.refreshSpace()
            root.refreshDevices()
            deviceTimer.start()
            Qt.callLater(() => list.forceActiveFocus())
        }
    }

    Connections {
        target: model

        function onReloaded() {
            const wanted = root.selectAfterReload
            const reset = root.resetSelectionOnReload
            root.selectAfterReload = ""
            root.resetSelectionOnReload = false
            // The list model updates a beat after the signal; pick the row
            // then, so a rename or an opened folder doesn't land on a
            // neighbour because of a transient index during the rebuild.
            Qt.callLater(() => root.finishReload(wanted, reset))
        }
    }

    // ---- Paths and navigation -------------------------------------------
    function joinPath(folder, name) {
        return folder === "/" ? "/" + name : folder.replace(/\/+$/, "") + "/" + name
    }

    function parentOf(path) {
        if (path === "/") return "/"
        const clean = path.replace(/\/+$/, "")
        const slash = clean.lastIndexOf("/")
        return slash <= 0 ? "/" : clean.slice(0, slash)
    }

    function navigate(path) {
        const target = Files.normalize(path)
        if (target === Files.path) {
            model.reload()
            return
        }
        Files.path = target
    }

    function up() {
        if (Files.path !== "/") root.navigate(root.parentOf(Files.path))
    }

    function back() {
        if (root.historyIndex <= 0) return
        const target = root.history[root.historyIndex - 1]
        root.historyIndex--
        if (target === Files.path) return
        root.historyJump = true
        Files.path = target
    }

    function forward() {
        if (root.historyIndex >= root.history.length - 1) return
        const target = root.history[root.historyIndex + 1]
        root.historyIndex++
        if (target === Files.path) return
        root.historyJump = true
        Files.path = target
    }

    function screenUnderFocus() {
        const focused = Hyprland.focusedMonitor
        const screens = Quickshell.screens
        if (focused) {
            for (let i = 0; i < screens.length; i++)
                if (screens[i].name === focused.name) return screens[i]
        }
        return Screens.current
    }

    function dismiss() {
        Files.close()
    }

    function clampSelection() {
        const count = root.visibleEntries.length
        if (count === 0) {
            if (root.selected !== 0) root.selected = 0
            return
        }
        if (root.selected < 0) root.selected = 0
        else if (root.selected >= count) root.selected = count - 1
    }

    // Keep the selected row visible after a folder reload, a search or a
    // click. `selected` is the single source of truth; ListView's own
    // currentIndex is not used, so a model rebuild can't steal the selection.
    function syncSelection() {
        root.clampSelection()
        if (root.selected >= 0 && root.selected < list.count)
            list.positionViewAtIndex(root.selected, ListView.Contain)
    }

    function finishReload(wantedName, resetToTop) {
        if (wantedName !== "") {
            const at = root.visibleEntries.findIndex(entry => entry.name === wantedName)
            if (at >= 0) root.selected = at
        }
        if (resetToTop) root.selected = 0
        root.syncSelection()
    }

    function moveSelection(delta) {
        const count = root.visibleEntries.length
        if (count === 0) return
        root.selected = Math.max(0, Math.min(count - 1, root.selected + delta))
    }

    function setSort(key) {
        if (root.sortKey === key) root.sortAsc = !root.sortAsc
        else {
            root.sortKey = key
            root.sortAsc = true
        }
        root.selected = 0
    }

    function openEntry(entry) {
        if (!entry) return
        const full = root.joinPath(Files.path, entry.name)
        if (entry.type === "dir") {
            root.navigate(full)
            return
        }
        Quickshell.execDetached(["xdg-open", full])
        root.dismiss()
    }

    // ---- Free space ------------------------------------------------------
    function refreshSpace() {
        space.running = false
        space.command = ["df", "-B1", "--output=avail", Files.path]
        space.running = true
    }

    Process {
        id: space
        stdout: StdioCollector { id: spaceOut }
        onExited: (code) => {
            if (code !== 0) {
                root.freeBytes = 0
                return
            }
            const lines = spaceOut.text.trim().split("\n")
            const bytes = parseInt(lines[lines.length - 1])
            root.freeBytes = isNaN(bytes) ? 0 : bytes
        }
    }

    function refreshDevices() {
        deviceReader.running = false
        deviceReader.command = ["python3", model.script, "devices"]
        deviceReader.running = true
    }

    function activateDevice(device) {
        if (deviceAction.running) return
        if (device.mount) {
            root.navigate(device.mount)
            root.refreshSpace()
            list.forceActiveFocus()
            return
        }
        root.runDeviceAction("mount", device, device.path)
    }

    function ejectDevice(device) {
        if (!device || deviceAction.running) return
        root.runDeviceAction("eject", device, device.disk)
    }

    function runDeviceAction(action, device, blockPath) {
        root.activeDevice = {
            action: action,
            name: device.name,
            mount: device.mount,
            disk: device.disk,
            path: device.path
        }
        deviceAction.command = ["python3", model.script, action, blockPath]
        deviceAction.running = true
    }

    Timer {
        id: deviceTimer
        interval: 3000
        repeat: true
        onTriggered: root.refreshDevices()
    }

    Process {
        id: deviceReader
        stdout: StdioCollector { id: devicesOut }
        onExited: (code) => {
            if (code !== 0) {
                root.devices = []
                return
            }
            try {
                const parsed = JSON.parse(devicesOut.text)
                root.devices = Array.isArray(parsed) ? parsed : []
            } catch (failure) {
                root.devices = []
            }
        }
    }

    Process {
        id: deviceAction
        stdout: StdioCollector { id: deviceActionOut }
        stderr: StdioCollector { id: deviceActionError }
        onExited: (code) => {
            const current = root.activeDevice
            root.activeDevice = null
            root.refreshDevices()
            if (code !== 0) {
                root.notify(deviceActionError.text.trim() || "Could not " + (current ? current.action : "access") + " the drive", true)
                return
            }

            if (current && current.action === "mount") {
                const mountpoint = deviceActionOut.text.trim()
                if (!mountpoint) {
                    root.notify("Drive mounted, but its location could not be found", true)
                    return
                }
                root.navigate(mountpoint)
                root.refreshSpace()
                root.notify("Opened " + current.name, false)
                Qt.callLater(() => list.forceActiveFocus())
            } else if (current && current.action === "eject") {
                if (current.mount && (Files.path === current.mount || Files.path.indexOf(current.mount + "/") === 0))
                    root.navigate(Files.home)
                root.notify("Safely ejected " + current.name, false)
            }
        }
    }

    onSelectedChanged: {
        if (root.selected < 0) {
            if (root.visibleEntries.length > 0) root.selected = 0
            return
        }
        if (root.selected < list.count)
            list.positionViewAtIndex(root.selected, ListView.Contain)
    }

    onVisibleEntriesChanged: root.clampSelection()

    // ---- Messages --------------------------------------------------------
    function notify(text, isError) {
        root.notice = text
        root.noticeIsError = isError === true
        noticeTimer.restart()
    }

    Timer {
        id: noticeTimer
        interval: 3200
        onTriggered: {
            root.notice = ""
            root.noticeIsError = false
        }
    }

    // ---- Small sheet actions --------------------------------------------
    function beginRename() {
        if (!root.selectedEntry) return
        root.pendingEntry = root.selectedEntry
        root.promptError = ""
        root.prompt = "rename"
    }

    function beginNewFolder() {
        root.pendingEntry = null
        root.promptError = ""
        root.prompt = "newfolder"
    }

    function askTrash() {
        if (!root.selectedEntry) return
        root.pendingEntry = root.selectedEntry
        root.promptError = ""
        root.prompt = "trash"
    }

    function cancelPrompt() {
        root.prompt = ""
        root.promptError = ""
        root.pendingEntry = null
        Qt.callLater(() => list.forceActiveFocus())
    }

    function confirmPrompt(text) {
        if (root.prompt === "trash") {
            root.doTrash()
            return
        }

        const name = text.trim()
        if (name === "") {
            root.promptError = "Please type a name."
            return
        }
        if (name === "." || name === ".." || name.indexOf("/") >= 0) {
            root.promptError = "A name cannot contain /"
            return
        }

        const clash = model.raw.some(entry => entry.name === name)
        if (root.prompt === "rename") {
            if (!root.pendingEntry) {
                root.cancelPrompt()
                return
            }
            if (name === root.pendingEntry.name) {
                root.cancelPrompt()
                return
            }
            if (clash) {
                root.promptError = "There is already an item with that name."
                return
            }
            root.runRename(root.pendingEntry, name)
        } else {
            if (clash) {
                root.promptError = "There is already an item with that name."
                return
            }
            root.runMkdir(name)
        }
    }

    function runRename(entry, name) {
        const from = root.joinPath(Files.path, entry.name)
        const to = root.joinPath(Files.path, name)
        root.cancelPrompt()

        renamer.running = false
        renamer.command = ["mv", "-n", "--", from, to]
        renamer.running = true
        root.selectAfterReload = name
    }

    function runMkdir(name) {
        const target = root.joinPath(Files.path, name)
        root.cancelPrompt()

        folderMaker.running = false
        folderMaker.command = ["mkdir", "--", target]
        folderMaker.running = true
        root.selectAfterReload = name
    }

    function doTrash() {
        if (!root.pendingEntry) {
            root.cancelPrompt()
            return
        }
        const entry = root.pendingEntry
        const target = root.joinPath(Files.path, entry.name)
        root.cancelPrompt()

        trasher.running = false
        trasher.command = ["python3", model.script, "trash", target]
        trasher.running = true
        root.notice = "Moving \"" + entry.name + "\" to the Trash…"
        root.noticeIsError = false
    }

    function copyPath() {
        if (!root.selectedEntry) return
        Quickshell.execDetached([
            "wl-copy",
            root.joinPath(Files.path, root.selectedEntry.name)
        ])
        root.notify("Path copied", false)
    }

    Process {
        id: renamer
        stderr: StdioCollector { id: renameError }
        onExited: (code) => {
            if (code === 0) {
                root.notify("Renamed", false)
            } else {
                root.selectAfterReload = ""
                root.notify(renameError.text.trim() || "Could not rename that item", true)
            }
            model.reload()
        }
    }

    Process {
        id: folderMaker
        stderr: StdioCollector { id: mkdirError }
        onExited: (code) => {
            if (code === 0) {
                root.notify("Folder created", false)
            } else {
                root.selectAfterReload = ""
                root.notify(mkdirError.text.trim() || "Could not create that folder", true)
            }
            model.reload()
        }
    }

    Process {
        id: trasher
        stderr: StdioCollector { id: trashError }
        onExited: (code) => {
            if (code === 0) {
                root.notify("Moved to the Trash", false)
            } else {
                root.notify(trashError.text.trim() || "Could not move that to the Trash", true)
            }
            root.refreshSpace()
            model.reload()
        }
    }

    // ---- Keyboard --------------------------------------------------------
    function handleEscape() {
        if (root.prompt !== "") {
            root.cancelPrompt()
            return
        }
        if (search.text !== "") {
            search.text = ""
            root.query = ""
            Qt.callLater(() => list.forceActiveFocus())
            return
        }
        root.dismiss()
    }

    function handleKey(event) {
        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0
        const alt = (event.modifiers & Qt.AltModifier) !== 0

        // The sheet owns the keyboard while it is open. This is only a safety
        // net for Enter / Escape when its own focus item wasn't reached.
        if (root.prompt !== "") {
            if (event.key === Qt.Key_Escape) {
                root.cancelPrompt()
                event.accepted = true
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                if (root.prompt === "trash") root.confirmPrompt("")
                event.accepted = true
            }
            return
        }

        if (event.key === Qt.Key_Escape) {
            root.handleEscape()
            event.accepted = true
            return
        }

        if (ctrl && event.key === Qt.Key_N) {
            root.beginNewFolder()
            event.accepted = true
            return
        }
        if (ctrl && event.key === Qt.Key_R) {
            if (shift) model.reload()
            else root.beginRename()
            event.accepted = true
            return
        }
        if (ctrl && shift && event.key === Qt.Key_C) {
            root.copyPath()
            event.accepted = true
            return
        }
        if (ctrl && event.key === Qt.Key_H) {
            root.showHidden = !root.showHidden
            event.accepted = true
            return
        }
        if (ctrl && event.key === Qt.Key_F) {
            search.forceActiveFocus()
            search.selectAll()
            event.accepted = true
            return
        }
        if (alt && event.key === Qt.Key_Left) {
            root.back()
            event.accepted = true
            return
        }
        if (alt && event.key === Qt.Key_Right) {
            root.forward()
            event.accepted = true
            return
        }
        if (ctrl && event.key === Qt.Key_J) {
            root.moveSelection(1)
            event.accepted = true
            return
        }
        if (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
            root.moveSelection(-1)
            event.accepted = true
            return
        }

        // From here on, a focused search field keeps its keys (letters,
        // Backspace, Delete, Return) to itself.
        if (search.activeFocus) return

        if (event.key === Qt.Key_Down) {
            root.moveSelection(1); event.accepted = true
        } else if (event.key === Qt.Key_Up) {
            root.moveSelection(-1); event.accepted = true
        } else if (event.key === Qt.Key_Home) {
            root.selected = 0; event.accepted = true
        } else if (event.key === Qt.Key_End) {
            root.selected = Math.max(0, root.visibleEntries.length - 1); event.accepted = true
        } else if (event.key === Qt.Key_PageDown) {
            root.moveSelection(10); event.accepted = true
        } else if (event.key === Qt.Key_PageUp) {
            root.moveSelection(-10); event.accepted = true
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.openEntry(root.selectedEntry); event.accepted = true
        } else if (event.key === Qt.Key_Backspace) {
            root.up(); event.accepted = true
        } else if (event.key === Qt.Key_Delete || (ctrl && event.key === Qt.Key_D)) {
            root.askTrash(); event.accepted = true
        } else if (event.key === Qt.Key_Space) {
            root.moveSelection(8); event.accepted = true
        } else if (event.key === Qt.Key_Period) {
            root.showHidden = !root.showHidden; event.accepted = true
        } else if (event.key === Qt.Key_Slash) {
            search.forceActiveFocus(); event.accepted = true
        } else if (!ctrl && !alt && event.text.length === 1 && event.text.charCodeAt(0) >= 32) {
            // Type-ahead: start filtering with whatever you typed.
            search.forceActiveFocus()
            search.text = event.text
            event.accepted = true
        }
    }

    // ---- The dimmed backdrop --------------------------------------------
    Rectangle {
        id: scrim
        anchors.fill: parent
        color: "#000000"
        opacity: root.opened ? (Theme.dark ? 0.55 : 0.28) : 0
        Behavior on opacity {
            NumberAnimation { duration: Theme.fadeMs; easing.type: Easing.OutCubic }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.prompt !== "" ? root.cancelPrompt() : root.dismiss()
        }
    }

    // The wallpaper on top of the scrim; the card sits on this.
    Image {
        id: wallpaper
        anchors.fill: parent
        source: root.wallpaperSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: root.opened && status === Image.Ready ? 1 : 0
        visible: opacity > 0
        Behavior on opacity {
            NumberAnimation { duration: Theme.fadeMs; easing.type: Easing.OutCubic }
        }
    }

    Rectangle {
        anchors.fill: parent
        visible: wallpaper.visible
        opacity: root.opened ? 1 : 0
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.dark ? "#99050A18" : "#80FFFFFF" }
            GradientStop { position: 1.0; color: Theme.dark ? "#D9050A18" : "#D9FFFFFF" }
        }
        Behavior on opacity {
            NumberAnimation { duration: Theme.fadeMs; easing.type: Easing.OutCubic }
        }
    }

    // ---- The card --------------------------------------------------------
    Rectangle {
        id: card

        anchors.centerIn: parent
        width: root.cardWidth
        height: root.cardHeight
        radius: Theme.radiusLg + 4
        color: Theme.surfaceRaised
        border.width: 1
        border.color: Theme.separator
        clip: true

        opacity: root.opened ? 1 : 0
        scale: root.opened ? 1 : 0.975
        Behavior on opacity {
            NumberAnimation { duration: Theme.fadeMs; easing.type: Easing.OutCubic }
        }
        Behavior on scale {
            enabled: !Theme.reducedMotion
            Spring { epsilon: 0.001 }
        }

        focus: true
        Keys.onPressed: (event) => root.handleKey(event)

        // Clicking an empty part of the card must not fall through to the
        // scrim behind it.
        MouseArea { anchors.fill: parent }

        // ---- Header ------------------------------------------------------
        Item {
            id: header
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 66

            Row {
                id: navButtons
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                ToolbarButton {
                    icon: "chevron-left"; label: "Back"
                    enabled: root.historyIndex > 0
                    onClicked: root.back()
                }
                ToolbarButton {
                    icon: "chevron-right"; label: "Forward"
                    enabled: root.historyIndex < root.history.length - 1
                    onClicked: root.forward()
                }
                ToolbarButton {
                    icon: "arrow-up"; label: "Parent folder"
                    enabled: Files.path !== "/"
                    onClicked: root.up()
                }
            }

            Flickable {
                id: crumbFlick
                anchors.left: navButtons.right
                anchors.leftMargin: 10
                anchors.right: searchBox.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                height: 26
                contentWidth: crumbRow.width
                contentHeight: height
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                flickableDirection: Flickable.HorizontalFlick

                Row {
                    id: crumbRow
                    height: parent.height
                    spacing: 0

                    Repeater {
                        model: root.crumbs

                        delegate: Row {
                            required property var modelData
                            required property int index
                            height: parent.height

                            Crumb {
                                label: modelData.label
                                current: index === root.crumbs.length - 1
                                onClicked: root.navigate(modelData.path)
                            }

                            Icon {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: index < root.crumbs.length - 1
                                name: "chevron-right"
                                size: 12
                                color: Theme.textTertiary
                            }
                        }
                    }
                }

                function scrollToEnd() {
                    contentX = Math.max(0, contentWidth - width)
                }

                onContentWidthChanged: Qt.callLater(scrollToEnd)
                onWidthChanged: Qt.callLater(scrollToEnd)
            }

            // ---- Search / filter ----------------------------------------
            Rectangle {
                id: searchBox
                anchors.right: parent.right
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: root.searchWidth
                height: 32
                radius: 16
                color: Theme.surfaceAlt
                border.width: search.activeFocus ? 1 : 0
                border.color: Theme.accent

                Icon {
                    anchors.left: parent.left
                    anchors.leftMargin: 11
                    anchors.verticalCenter: parent.verticalCenter
                    name: "search"
                    size: 14
                    color: Theme.textSecondary
                }

                TextInput {
                    id: search
                    anchors.left: parent.left
                    anchors.leftMargin: 33
                    anchors.right: clearButton.left
                    anchors.rightMargin: 4
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    selectionColor: Theme.accentFill
                    selectedTextColor: Theme.accentText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fsSmall
                    clip: true

                    cursorDelegate: Rectangle {
                        width: 2
                        radius: 1
                        color: Theme.accent
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Search this folder"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsSmall
                        visible: search.text === ""
                    }

                    onTextChanged: {
                        root.query = text
                        root.selected = 0
                    }

                    Keys.onDownPressed: root.moveSelection(1)
                    Keys.onUpPressed: root.moveSelection(-1)
                    Keys.onReturnPressed: root.openEntry(root.selectedEntry)
                    Keys.onEnterPressed: root.openEntry(root.selectedEntry)
                }

                Rectangle {
                    id: clearButton
                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 18
                    height: 18
                    radius: 9
                    visible: search.text !== ""
                    color: clearMouse.containsMouse ? Theme.border : "transparent"

                    Icon {
                        anchors.centerIn: parent
                        name: "x"
                        size: 11
                        color: Theme.textSecondary
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            search.text = ""
                            search.forceActiveFocus()
                        }
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: "Clear search"
                }
            }
        }

        Rectangle {
            id: headerLine
            anchors.top: header.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.separator
        }

        // ---- Footer ------------------------------------------------------
        Item {
            id: footer
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 38

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.separator
            }

            Label {
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.right: footerButtons.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: root.statusText
                elide: Text.ElideRight
                color: root.noticeIsError || model.error !== "" ? Theme.dangerText : Theme.textSecondary
                font.pixelSize: Theme.fsSmall
                font.letterSpacing: 0.1
            }

            Row {
                id: footerButtons
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                ToolbarButton {
                    width: 28; height: 28; glyphSize: 15
                    icon: "plus"; label: "New folder"
                    onClicked: root.beginNewFolder()
                }
                ToolbarButton {
                    width: 28; height: 28; glyphSize: 15
                    icon: "pencil"; label: "Rename"
                    enabled: root.selectedEntry !== null
                    onClicked: root.beginRename()
                }
                ToolbarButton {
                    width: 28; height: 28; glyphSize: 15
                    icon: "trash"; label: "Move to Trash"
                    enabled: root.selectedEntry !== null
                    onClicked: root.askTrash()
                }
            }
        }

        Rectangle {
            id: footerLine
            anchors.bottom: footer.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: 1
            color: Theme.separator
        }

        // ---- Sidebar -----------------------------------------------------
        Item {
            id: sidebar
            anchors.top: headerLine.bottom
            anchors.bottom: footerLine.top
            anchors.left: parent.left
            width: root.sidebarWidth

            Rectangle {
                anchors.fill: parent
                color: Theme.background
            }

            Flickable {
                anchors.fill: parent
                anchors.topMargin: 12
                anchors.bottomMargin: 10
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                contentWidth: width
                contentHeight: placesColumn.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: placesColumn
                    width: parent.width
                    spacing: 2

                    Label {
                        leftPadding: 9
                        bottomPadding: 3
                        text: "PLACES"
                        color: Theme.textTertiary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Repeater {
                        model: root.places

                        delegate: PlaceRow {
                            required property var modelData
                            width: placesColumn.width
                            label: modelData.label
                            icon: modelData.icon
                            current: Files.path === modelData.path
                            onClicked: root.navigate(modelData.path)
                        }
                    }

                    Item { width: 1; height: 10 }

                    Label {
                        leftPadding: 9
                        bottomPadding: 3
                        text: "COMPUTER"
                        color: Theme.textTertiary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    PlaceRow {
                        width: placesColumn.width
                        label: "File System"
                        icon: "hard-drive"
                        current: Files.path === "/"
                        onClicked: root.navigate("/")
                    }

                    Item { width: 1; height: 10 }

                    Label {
                        leftPadding: 9
                        bottomPadding: 3
                        text: "DEVICES"
                        color: Theme.textTertiary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.8
                    }

                    Repeater {
                        model: root.devices

                        delegate: DeviceRow {
                            required property var modelData
                            width: placesColumn.width
                            label: modelData.name
                            mounted: modelData.mount !== ""
                            busy: deviceAction.running && root.activeDevice
                                && root.activeDevice.path === modelData.path
                            onActivated: root.activateDevice(modelData)
                            onEjectRequested: root.ejectDevice(modelData)
                        }
                    }

                    Label {
                        visible: root.devices.length === 0
                        leftPadding: 9
                        text: "No removable drives"
                        color: Theme.textTertiary
                        font.pixelSize: Theme.fsSmall
                    }
                }
            }

            Rectangle {
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: 1
                color: Theme.separator
            }
        }

        // ---- Files -------------------------------------------------------
        Item {
            id: content
            anchors.top: headerLine.bottom
            anchors.bottom: footerLine.top
            anchors.left: sidebar.right
            anchors.right: parent.right

            Item {
                id: columnHeader
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 28

                Row {
                    id: nameHeading
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Label {
                        text: "Name"
                        color: root.sortKey === "name" ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.3
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.sortKey === "name"
                        name: root.sortAsc ? "chevron-up" : "chevron-down"
                        size: 11
                        color: Theme.textSecondary
                    }
                }

                MouseArea {
                    anchors.fill: nameHeading
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setSort("name")
                }

                Row {
                    id: sizeHeading
                    anchors.right: modifiedHeading.left
                    anchors.rightMargin: 18
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Label {
                        text: "Size"
                        color: root.sortKey === "size" ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.3
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.sortKey === "size"
                        name: root.sortAsc ? "chevron-up" : "chevron-down"
                        size: 11
                        color: Theme.textSecondary
                    }
                }

                MouseArea {
                    anchors.fill: sizeHeading
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setSort("size")
                }

                Row {
                    id: modifiedHeading
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 4

                    Label {
                        text: "Modified"
                        color: root.sortKey === "modified" ? Theme.textPrimary : Theme.textSecondary
                        font.pixelSize: Theme.fsCaption
                        font.weight: Font.DemiBold
                        font.letterSpacing: 0.3
                    }
                    Icon {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: root.sortKey === "modified"
                        name: root.sortAsc ? "chevron-up" : "chevron-down"
                        size: 11
                        color: Theme.textSecondary
                    }
                }

                MouseArea {
                    anchors.fill: modifiedHeading
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.setSort("modified")
                }
            }

            ListView {
                id: list
                anchors.top: columnHeader.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 6
                anchors.rightMargin: 6
                anchors.bottomMargin: 8
                clip: true
                spacing: 1
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                focus: true

                // The list takes keyboard focus when the window opens, so it
                // must run the same key handling as the card (otherwise its
                // built-in up/down navigation would eat the arrows).
                Keys.onPressed: (event) => root.handleKey(event)

                model: ScriptModel {
                    values: root.visibleEntries
                    objectProp: "name"
                }

                delegate: FileRow {
                    selected: index === root.selected
                    onSelectedRequested: root.selected = index
                    onActivated: root.openEntry(modelData)
                }
            }

            // ---- Empty and error states --------------------------------
            Column {
                anchors.centerIn: list
                spacing: 6
                visible: !model.loading && model.error === "" && root.visibleEntries.length === 0

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: root.query.trim() !== "" ? "search" : "folder"
                    size: 28
                    color: Theme.textTertiary
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.query.trim() !== "" ? "No matches" : "This folder is empty"
                    font.weight: Font.Medium
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.query.trim() !== ""
                    text: "Try a different search"
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsSmall
                }
            }

            Column {
                anchors.centerIn: list
                width: Math.min(360, content.width - 48)
                spacing: 7
                visible: model.error !== ""

                Icon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "circle-alert"
                    size: 28
                    color: Theme.dangerText
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: model.error
                    color: Theme.textPrimary
                    font.weight: Font.Medium
                    wrapMode: Text.WordWrap
                }
                Label {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: "Choose Home or File System in the sidebar."
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsSmall
                    wrapMode: Text.WordWrap
                }
            }

            Label {
                anchors.centerIn: list
                visible: model.loading && model.error === ""
                text: "Loading…"
                color: Theme.textSecondary
                font.pixelSize: Theme.fsSmall
            }
        }

        // ---- The rename / new folder / trash sheet ----------------------
        PromptOverlay {
            mode: root.prompt
            entryName: root.pendingEntry ? root.pendingEntry.name : ""
            entryIsDir: root.pendingEntry ? root.pendingEntry.type === "dir" : true
            errorText: root.promptError
            onConfirmed: (text) => root.confirmPrompt(text)
            onCancelled: root.cancelPrompt()
            onEdited: root.promptError = ""
        }
    }

    // Breadcrumb pieces. Inside your home folder the trail starts at "Home"
    // (no redundant File System > home > Home), otherwise at File System.
    readonly property var crumbs: {
        const home = Files.home
        const path = Files.path

        if (path === home || path.indexOf(home + "/") === 0) {
            const rest = path.slice(home.length).split("/").filter(part => part.length > 0)
            const pieces = [{ label: "Home", path: home }]
            let built = home
            for (let i = 0; i < rest.length; i++) {
                built += "/" + rest[i]
                pieces.push({ label: rest[i], path: built })
            }
            return pieces
        }

        const parts = path.split("/").filter(part => part.length > 0)
        const pieces = [{ label: "File System", path: "/" }]
        let built = ""
        for (let i = 0; i < parts.length; i++) {
            built += "/" + parts[i]
            pieces.push({ label: parts[i], path: built })
        }
        return pieces
    }

    // Sidebar places: Home first, then the folders in user-dirs.dirs that
    // actually exist. Filled once at startup by xdg-user-dir.
    property var places: [{ label: "Home", path: Files.home, icon: "house" }]

    Process {
        id: placesReader
        running: true
        command: ["sh", "-c",
            'for key in DESKTOP DOCUMENTS DOWNLOAD MUSIC PICTURES VIDEOS; do ' +
            'path=$(xdg-user-dir "$key"); ' +
            '[ -d "$path" ] && printf "%s\\t%s\\n" "$key" "$path"; done']
        stdout: StdioCollector {
            onStreamFinished: root.readPlaces(this.text)
        }
    }

    function readPlaces(text) {
        const names = {
            DESKTOP: "Desktop",
            DOCUMENTS: "Documents",
            DOWNLOAD: "Downloads",
            MUSIC: "Music",
            PICTURES: "Pictures",
            VIDEOS: "Videos"
        }
        const icons = {
            DESKTOP: "monitor",
            DOCUMENTS: "file-text",
            DOWNLOAD: "download",
            MUSIC: "music",
            PICTURES: "image",
            VIDEOS: "video"
        }

        const result = [{ label: "Home", path: Files.home, icon: "house" }]
        const lines = text.split("\n")

        for (let i = 0; i < lines.length; i++) {
            const tab = lines[i].indexOf("\t")
            if (tab < 0) continue
            const key = lines[i].slice(0, tab)
            const path = Files.normalize(lines[i].slice(tab + 1))
            if (path === Files.home) continue
            if (result.some(place => place.path === path)) continue
            result.push({
                label: names[key] || key,
                path: path,
                icon: icons[key] || "folder"
            })
        }
        root.places = result
    }

    // IPC: what Hyprland keybinds and scripts call.
    IpcHandler {
        target: "files"

        function toggle(): void {
            if (Files.opened) Files.close()
            else Files.open()
        }

        function open(path: string): void {
            Files.open(path)
        }

        function close(): void {
            Files.close()
        }
    }

    // One breadcrumb.
    component Crumb: Rectangle {
        id: crumb

        property string label: ""
        property bool current: false

        signal clicked()

        width: crumbLabel.implicitWidth + 14
        height: 24
        radius: 7
        color: crumbArea.containsMouse ? Theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        Label {
            id: crumbLabel
            anchors.centerIn: parent
            text: crumb.label
            color: crumb.current ? Theme.textPrimary : Theme.textSecondary
            font.pixelSize: Theme.fsSmall
            font.weight: crumb.current ? Font.DemiBold : Font.Normal
        }

        MouseArea {
            id: crumbArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: crumb.clicked()
        }

        Accessible.role: Accessible.Button
        Accessible.name: "Open " + crumb.label
    }

    // One removable volume in the sidebar. Clicking the row mounts or opens;
    // the eject control always goes through UDisks and safely unmounts first.
    component DeviceRow: Rectangle {
        id: deviceRow

        property string label: ""
        property bool mounted: false
        property bool busy: false

        signal activated()
        signal ejectRequested()

        height: 34
        radius: 9
        color: deviceArea.containsMouse ? Theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        MouseArea {
            id: deviceArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: deviceRow.activated()
        }

        Icon {
            id: deviceIcon
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            name: "hard-drive"
            size: 15
            color: deviceRow.mounted ? Theme.accent : Theme.textSecondary
        }

        Rectangle {
            id: ejectControl
            anchors.right: parent.right
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            width: 26
            height: 26
            radius: 7
            color: ejectArea.containsMouse ? Theme.fill : "transparent"
            opacity: deviceRow.busy ? 0.45 : 1

            Icon {
                anchors.centerIn: parent
                name: "eject"
                size: 14
                color: Theme.textSecondary
            }

            MouseArea {
                id: ejectArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: !deviceRow.busy
                cursorShape: Qt.PointingHandCursor
                onClicked: (mouse) => {
                    mouse.accepted = true
                    deviceRow.ejectRequested()
                }
            }
        }

        Label {
            anchors.left: deviceIcon.right
            anchors.leftMargin: 8
            anchors.right: actionLabel.left
            anchors.rightMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: deviceRow.label
            horizontalAlignment: Format.hasArabic(deviceRow.label) ? Text.AlignRight : Text.AlignLeft
            font.family: Format.hasArabic(deviceRow.label) ? Format.arabicFont : Theme.fontFamily
            font.pixelSize: Theme.fsSmall
            color: Theme.textPrimary
            elide: Text.ElideRight
        }

        Label {
            id: actionLabel
            anchors.right: ejectControl.left
            anchors.rightMargin: 5
            anchors.verticalCenter: parent.verticalCenter
            text: deviceRow.busy ? "…" : deviceRow.mounted ? "Open" : "Mount"
            color: Theme.textTertiary
            font.pixelSize: 9
        }

        Accessible.role: Accessible.Button
        Accessible.name: (deviceRow.mounted ? "Open " : "Mount ") + deviceRow.label
    }

    // One row in the sidebar.
    component PlaceRow: Rectangle {
        id: place

        property string label: ""
        property string icon: "folder"
        property bool current: false

        signal clicked()

        height: 32
        radius: 9
        color: place.current
            ? Theme.accentFill
            : placeArea.containsMouse ? Theme.surfaceAlt : "transparent"
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        Icon {
            id: placeIcon
            anchors.left: parent.left
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            name: place.icon
            size: 16
            color: place.current ? Theme.accentText : Theme.textSecondary
        }

        Label {
            anchors.left: placeIcon.right
            anchors.leftMargin: 9
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: place.label
            elide: Text.ElideRight
            color: place.current ? Theme.accentText : Theme.textPrimary
            font.pixelSize: Theme.fsSmall
            font.weight: place.current ? Font.DemiBold : Font.Normal
        }

        MouseArea {
            id: placeArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: place.clicked()
        }

        Accessible.role: Accessible.Button
        Accessible.name: place.label
    }
}
