// ClipboardView.qml  -  clipboard history.
//
//   click a row / Enter   -> copy it again and close (then paste with Ctrl+V)
//   the x on a row        -> remove that entry   (or Shift+Delete, or Ctrl+D)
//   the bin, top right    -> clear everything (asks once more first)
//   Up / Down / scroll    -> move       Escape -> close
//
// How it works: two small background programs do the real work.
//   wl-paste --watch cliphist store   (started by hypr/autostarts.lua)
//        remembers everything you copy
//   cliphist                          lists / restores / deletes the history
// So you need these installed:   cliphist  and  wl-clipboard
//   Arch:    sudo pacman -S cliphist wl-clipboard
//   Debian:  sudo apt install cliphist wl-clipboard
//
// Images are listed too (as "Image"), and can be copied back, but no
// thumbnail is shown.

import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Page {
    id: root

    signal closeRequested()

    property var entries: []            // { id, line, text, isImage }
    property bool toolsMissing: false
    property bool confirmClear: false   // the bin was pressed once

    // Island.qml calls this each time the clipboard opens.
    function grabFocus() {
        search.text = ""
        list.currentIndex = 0
        root.confirmClear = false
        search.forceActiveFocus()
    }

    // Read the history fresh every time we open.
    onActiveChanged: {
        if (!active) return
        checkTools.running = true
        listHistory.running = true
    }

    // What the list shows: entries matching the search text.
    readonly property var results: {
        const q = search.text.trim().toLowerCase()
        if (q === "") return root.entries
        return root.entries.filter(e => e.text.toLowerCase().includes(q))
    }

    function copy(entry) {
        if (!entry) return
        Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", entry.id])
        root.closeRequested()
    }

    function remove(entry) {
        if (!entry) return
        // cliphist wants the whole listed line on its input to know which one.
        deleter.command = ["sh", "-c", 'printf "%s\\n" "$1" | cliphist delete', "sh", entry.line]
        deleter.running = true
    }

    function clearAll() {
        if (!root.confirmClear) { root.confirmClear = true; return }
        root.confirmClear = false
        wiper.running = true
    }

    // ---- Talking to the system -------------------------------------------
    Process {
        id: checkTools
        command: ["sh", "-c", "command -v cliphist >/dev/null && command -v wl-copy >/dev/null"]
        onExited: (code) => { root.toolsMissing = (code !== 0) }
    }

    Process {
        id: listHistory
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                const lines = this.text.split("\n")
                for (let i = 0; i < lines.length && out.length < 200; i++) {
                    const line = lines[i]
                    const tab = line.indexOf("\t")
                    if (tab <= 0) continue
                    const text = line.slice(tab + 1)
                    out.push({
                        id: line.slice(0, tab),
                        line: line,
                        text: text,
                        isImage: text.indexOf("[[ binary data") === 0
                    })
                }
                root.entries = out
            }
        }
    }

    Process {
        id: deleter
        onExited: listHistory.running = true
    }

    Process {
        id: wiper
        command: ["cliphist", "wipe"]
        onExited: listHistory.running = true
    }

    // ---- Search row -------------------------------------------------------
    Item {
        id: searchBox
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 60

        Icon {
            id: searchIcon
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            size: 16
            color: Theme.textSecondary
        }

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 24 + 16 + 12
            anchors.rightMargin: 24 + 40 + 8
            verticalAlignment: TextInput.AlignVCenter
            color: Theme.textPrimary
            selectionColor: Theme.accentFill
            selectedTextColor: Theme.accentText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fsTitle
            clip: true

            cursorDelegate: Rectangle {
                width: 2
                radius: 1
                color: Theme.accent
            }

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Search clipboard..."
                color: Theme.textSecondary
                font.pixelSize: Theme.fsTitle
                visible: search.text === ""
            }

            Keys.onEscapePressed: root.closeRequested()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onReturnPressed: root.copy(root.results[list.currentIndex])
            Keys.onEnterPressed: root.copy(root.results[list.currentIndex])
            // Remove the entry: Shift + Delete, or Ctrl + D (no Delete key on a 60% keyboard).
            // Move: arrow keys, or Ctrl + J / N = down, Ctrl + K / P = up.
            Keys.onPressed: (event) => {
                const ctrl = event.modifiers & Qt.ControlModifier
                if (event.key === Qt.Key_Delete && (event.modifiers & Qt.ShiftModifier)) {
                    root.remove(root.results[list.currentIndex]); event.accepted = true
                } else if (ctrl && event.key === Qt.Key_D) {
                    root.remove(root.results[list.currentIndex]); event.accepted = true
                } else if (ctrl && (event.key === Qt.Key_J || event.key === Qt.Key_N)) {
                    list.incrementCurrentIndex(); event.accepted = true
                } else if (ctrl && (event.key === Qt.Key_K || event.key === Qt.Key_P)) {
                    list.decrementCurrentIndex(); event.accepted = true
                }
            }

            onTextChanged: list.currentIndex = 0
        }

        // Clear-all button (bin). First press asks, second press does it.
        Rectangle {
            id: clearButton
            anchors.right: parent.right
            anchors.rightMargin: 18
            anchors.verticalCenter: parent.verticalCenter
            height: 32
            width: root.confirmClear ? clearLabel.implicitWidth + 28 : 32
            radius: 16
            color: root.confirmClear ? Theme.dangerFill
                 : clearArea.containsMouse ? Theme.border : Theme.surfaceAlt
            visible: root.entries.length > 0
            Behavior on width { enabled: !Theme.reducedMotion; Spring { epsilon: 0.05 } }
            Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

            Icon {
                anchors.centerIn: parent
                visible: !root.confirmClear
                name: "trash"
                size: 15
                color: Theme.textPrimary
            }
            Label {
                id: clearLabel
                anchors.centerIn: parent
                visible: root.confirmClear
                text: "Clear all?"
                color: Theme.accentText
                font.pixelSize: Theme.fsSmall
                font.weight: Font.DemiBold
            }

            MouseArea {
                id: clearArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clearAll()
                // Moving away cancels the question.
                onContainsMouseChanged: { if (!containsMouse) root.confirmClear = false }
            }

            Accessible.role: Accessible.Button
            Accessible.name: "Clear clipboard history"
        }

        // The hairline under the search row.
        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            height: 1
            color: Theme.separator
        }
    }

    // ---- Nothing to show --------------------------------------------------
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 20
        spacing: 4
        visible: list.count === 0

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.toolsMissing ? "Clipboard history isn't set up"
                  : root.entries.length === 0 ? "Nothing copied yet"
                  : "No matches"
            font.weight: Font.Medium
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.toolsMissing
            text: "Install cliphist and wl-clipboard"
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
        }
    }

    // ---- The history ------------------------------------------------------
    ListView {
        id: list
        anchors.top: searchBox.bottom
        anchors.topMargin: 12
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        anchors.bottomMargin: 14
        clip: true
        spacing: 2
        highlightMoveDuration: 0
        boundsBehavior: Flickable.StopAtBounds

        model: ScriptModel { values: root.results }

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index

            readonly property bool selected: ListView.isCurrentItem

            width: list.width
            height: 46
            radius: 14
            color: selected ? Theme.surfaceAlt : "transparent"

            scale: rowArea.pressed ? 0.98 : 1
            Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

            // Accent bar on the selected row.
            Rectangle {
                visible: row.selected
                anchors.left: parent.left
                anchors.leftMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 24
                radius: 2
                color: Theme.accent
            }

            Rectangle {
                id: tile
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 34
                radius: 10
                color: Theme.surface
                border.width: 1
                border.color: Theme.separator

                Icon {
                    anchors.centerIn: parent
                    name: row.modelData.isImage ? "image" : "clipboard"
                    size: 16
                    color: Theme.textSecondary
                }
            }

            Column {
                anchors.left: tile.right
                anchors.leftMargin: 12
                anchors.right: removeButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Label {
                    width: parent.width
                    text: row.modelData.isImage ? "Image" : row.modelData.text
                    elide: Text.ElideRight
                    maximumLineCount: 1
                    font.pixelSize: Theme.fsBody
                    font.weight: Font.DemiBold
                }
                Label {
                    width: parent.width
                    text: row.modelData.isImage
                          ? row.modelData.text.replace("[[ binary data ", "").replace(" ]]", "")
                          : row.modelData.text.length + " characters"
                    elide: Text.ElideRight
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsSmall
                    font.letterSpacing: 0.1
                }
            }

            MouseArea {
                id: rowArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onEntered: list.currentIndex = row.index
                onClicked: root.copy(row.modelData)
            }

            // Remove this entry. Shown on the selected row, so it works with a
            // touchpad (point at the row, press the x).
            Rectangle {
                id: removeButton
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 28
                height: 28
                radius: 14
                visible: row.selected
                color: removeArea.containsMouse ? Theme.border : "transparent"

                Icon {
                    anchors.centerIn: parent
                    name: "x"
                    size: 14
                    color: Theme.textSecondary
                }

                MouseArea {
                    id: removeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.remove(row.modelData)
                }

                Accessible.role: Accessible.Button
                Accessible.name: "Remove from history"
            }
        }
    }
}
