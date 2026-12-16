// LauncherView.qml  -  app launcher.
//
// Flow:  type -> list filters -> Up/Down moves selection -> Enter launches.
//
// Data comes from DesktopEntries: Quickshell reads every installed app's
// .desktop file for us. Each entry has name, icon, comment and execute().
// (App icons come from your system icon theme; the search icon is ours.)

import Quickshell
import QtQuick
import "../core"
import "../services"

Page {
    id: root

    signal closeRequested()

    // Called by Island.qml each time the launcher opens.
    function focusSearch() {
        if (Settings.get("launcherClearSearch", true)) search.text = ""
        list.currentIndex = 0
        search.forceActiveFocus()
    }

    function launch(app) {
        if (!app) return
        app.execute()
        root.closeRequested()
    }

    // The filtered, sorted list. Because it reads `search.text`, QML re-runs
    // it on every keystroke by itself, this is a "binding".
    readonly property var results: {
        const query = search.text.trim().toLowerCase()

        const matches = DesktopEntries.applications.values.filter(app =>
            !app.noDisplay && app.name.toLowerCase().includes(query))

        // Apps whose name STARTS with what you typed come first, then A-Z.
        return matches.sort((a, b) => {
            const aStarts = a.name.toLowerCase().startsWith(query) ? 0 : 1
            const bStarts = b.name.toLowerCase().startsWith(query) ? 0 : 1
            if (aStarts !== bStarts) return aStarts - bStarts
            return a.name.toLowerCase().localeCompare(b.name.toLowerCase())
        })
    }

    // ---- Search row -------------------------------------------------------
    // Flat, no box and no coloured ring: just an icon, the text and a
    // hairline under it (like the reference). The caret is the only blue.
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
            anchors.rightMargin: 24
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

            // TextInput has no placeholder, so we draw our own.
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Search..."
                color: Theme.textSecondary
                font.pixelSize: Theme.fsTitle
                visible: search.text === ""
            }

            Keys.onEscapePressed: root.closeRequested()
            Keys.onDownPressed: list.incrementCurrentIndex()
            Keys.onUpPressed: list.decrementCurrentIndex()
            Keys.onReturnPressed: root.launch(root.results[list.currentIndex])
            Keys.onEnterPressed: root.launch(root.results[list.currentIndex])

            // No arrow keys (60% keyboard)? Ctrl + J / N = down, Ctrl + K / P = up.
            Keys.onPressed: (event) => {
                if (!(event.modifiers & Qt.ControlModifier)) return
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) { list.incrementCurrentIndex(); event.accepted = true }
                else if (event.key === Qt.Key_K || event.key === Qt.Key_P) { list.decrementCurrentIndex(); event.accepted = true }
            }

            onTextChanged: list.currentIndex = 0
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

    // ---- Results ----------------------------------------------------------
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

        // Keep the selected row in view when moving with the arrow keys.
        highlightMoveDuration: 0

        // ScriptModel turns our JS array into a proper list model and, when
        // the array changes, only updates what differs (no full rebuild).
        model: ScriptModel { values: root.results }

        // Nothing matched.
        Label {
            anchors.centerIn: parent
            visible: list.count === 0
            text: "No apps found"
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
        }

        // `delegate` = the template for ONE row.
        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index

            width: list.width
            height: 46
            radius: 14
            color: ListView.isCurrentItem ? Theme.surfaceAlt : "transparent"

            // Press feedback on pointer-down.
            scale: rowArea.pressed ? 0.98 : 1
            Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

            // "" if the icon doesn't exist in your icon theme.
            readonly property string iconSource: Quickshell.iconPath(modelData.icon, true)

            // Accent bar on the selected row.
            Rectangle {
                visible: row.ListView.isCurrentItem
                anchors.left: parent.left
                anchors.leftMargin: 5
                anchors.verticalCenter: parent.verticalCenter
                width: 3
                height: 24
                radius: 2
                color: Theme.accent
            }

            // Rounded tile behind the app icon, like the reference picture.
            Rectangle {
                id: iconBox
                anchors.left: parent.left
                anchors.leftMargin: 16
                anchors.verticalCenter: parent.verticalCenter
                width: 34
                height: 34
                radius: 10
                color: Theme.surface
                border.width: 1
                border.color: Theme.separator

                readonly property int pad: 6

                Image {
                    anchors.fill: parent
                    anchors.margins: iconBox.pad
                    visible: row.iconSource !== ""
                    source: row.iconSource
                    sourceSize: Qt.size(64, 64)
                    fillMode: Image.PreserveAspectFit
                }

                // No icon found? Show the app's first letter instead.
                Label {
                    anchors.centerIn: parent
                    visible: row.iconSource === ""
                    text: row.modelData.name.charAt(0).toUpperCase()
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsBody
                    font.weight: Font.Medium
                }
            }

            Column {
                anchors.left: iconBox.right
                anchors.leftMargin: 12
                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Label {
                    width: parent.width
                    text: row.modelData.name
                    elide: Text.ElideRight
                    font.pixelSize: Theme.fsTitle
                    font.weight: Font.DemiBold
                }

                Label {
                    width: parent.width
                    text: row.modelData.genericName || row.modelData.comment || ""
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
                onClicked: root.launch(row.modelData)
            }
        }
    }
}
