// HelpView.qml  -  the keyboard cheat sheet, right on screen, in four tabs.
//
// Open it with  SUPER + SHIFT + /  (the ? key)  or the "Keys" button in the
// control center. The same list, with explanations, is in the Obsidian notes
// that came with this setup.
//
// "Super" = the Windows / Command key.
// 60% keyboard: nothing here needs Print Screen, arrow keys or F-keys.

import QtQuick
import "../core"
import "../components"

Page {
    id: root

    signal closeRequested()

    property string tab: "island"

    // Each tab has a left and a right column of sections.
    // A row is  [ "keys", "what it does" ].
    readonly property var pages: ({
        island: {
            left: [
                { title: "Open the island's panels", rows: [
                    ["Super + R  /  Space", "Apps"],
                    ["Super + Shift + C",   "Control center"],
                    ["Super + Shift + V",   "Clipboard history"],
                    ["Super + Shift + W",   "Wallpapers"],
                    ["Super + Shift + N",   "Wi-Fi"],
                    ["Super + Ctrl + B",    "Bluetooth"],
                    ["Super + Shift + E",   "Power menu"],
                    ["Super + Shift + /",   "This help (the ? key)"] ] }
            ],
            right: [
                { title: "Monitors", rows: [
                    ["Super + Shift + D",   "Where the island lives"],
                    ["Super + Shift + I",   "Island to next monitor"],
                    ["Super + Alt + I",     "Island follows you"],
                    ["Super + ,  /  .",     "Focus other monitor"],
                    ["Super + Shift + ,  /  .", "Window to other monitor"] ] },
                { title: "Session", rows: [
                    ["Super + Shift + L",   "Lock the screen"],
                    ["Super + M",           "Exit Hyprland (log out)"] ] }
            ]
        },
        windows: {
            left: [
                { title: "Apps and windows", rows: [
                    ["Super + Q  /  Return", "Terminal"],
                    ["Super + B",           "Browser"],
                    ["Super + E",           "Files"],
                    ["Super + C",           "Close window"],
                    ["Super + V",           "Float / tile"],
                    ["Super + F",           "Fullscreen"],
                    ["Super + H J K L",     "Focus left / down / up / right"],
                    ["Super + Shift + arrows", "Move the window"] ] }
            ],
            right: [
                { title: "Workspaces", rows: [
                    ["Super + 1 ... 0",     "Go to workspace 1 ... 10"],
                    ["Super + Shift + 1 ... 0", "Send window there"],
                    ["Super + Tab",         "Previous workspace"],
                    ["Super + S",           "Show / hide scratchpad"],
                    ["Super + Shift + S",   "Window to scratchpad"] ] },
                { title: "Mouse and touchpad", rows: [
                    ["Super + drag",        "Move a window"],
                    ["Super + right-drag",  "Resize a window"],
                    ["3-finger swipe",      "Switch workspace"] ] }
            ]
        },
        files: {
            left: [
                { title: "Files window (Super + E)", rows: [
                    ["Enter / double click", "Open"],
                    ["Backspace",           "Parent folder"],
                    ["/ or just type",      "Search this folder"],
                    ["Ctrl + N",            "New folder"],
                    ["Ctrl + R",            "Rename"],
                    ["Delete / Ctrl + D",   "Move to Trash"],
                    ["Ctrl + H",            "Show hidden files"],
                    ["Esc",                 "Clear search, then close"] ] }
            ],
            right: [
                { title: "Moving around", rows: [
                    ["Ctrl + J  /  K",      "Down / up"],
                    ["Page Up / Page Down", "A page at a time"],
                    ["Home / End",          "First / last item"],
                    ["Alt + Left / Right",  "Back / forward"],
                    ["Ctrl + Shift + R",    "Refresh this folder"],
                    ["Ctrl + Shift + C",    "Copy the selected path"] ] }
            ]
        },
        capture: {
            left: [
                { title: "Screenshots (no Print Screen)", rows: [
                    ["Super + Shift + P",   "Region"],
                    ["Super + Ctrl + P",    "Whole screen"],
                    ["Super + Alt + P",     "Window"],
                    ["Super + Shift + A",   "Panel with buttons"] ] },
                { title: "Screen recording", rows: [
                    ["Super + Shift + R",   "Recording panel"],
                    ["Super + Ctrl + R",    "Start / stop at once"] ] }
            ],
            right: [
                { title: "Sound and light (no Fn keys)", rows: [
                    ["Super + ]  /  [",     "Volume up / down"],
                    ["Super + \\",          "Mute"],
                    ["Super + Shift + ]  /  [", "Brightness up / down"],
                    ["Super + Alt + ]  /  [",   "Next / previous song"],
                    ["Super + Alt + \\",    "Play / pause"] ] },
                { title: "In lists (launcher, clipboard...)", rows: [
                    ["Ctrl + J  /  K",      "Down / up (no arrow keys)"],
                    ["Ctrl + H  /  L",      "Left / right (wallpapers)"],
                    ["Ctrl + D",            "Remove (clipboard)"] ] }
            ]
        }
    })

    readonly property var page: pages[tab]

    Segmented {
        id: tabs
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.topMargin: 14
        anchors.leftMargin: 16
        width: 600
        options: [
            { key: "island",  label: "Island",            icon: "layout-grid" },
            { key: "windows", label: "Windows",             icon: "app-window" },
            { key: "files",   label: "Files",               icon: "folder" },
            { key: "capture", label: "Capture and sound",   icon: "camera" }
        ]
        current: root.tab
        onPicked: (key) => root.tab = key
    }

    // One column of sections. (An inline component can't see the ids of the
    // file around it, so the width is passed in.)
    component Sections: Column {
        id: col
        property var sections: []
        property real colWidth: 100
        width: colWidth
        spacing: 14

        Repeater {
            model: col.sections

            delegate: Column {
                id: sec
                required property var modelData
                width: col.width
                spacing: 4

                Label {
                    text: sec.modelData.title
                    font.weight: Font.DemiBold
                    font.pixelSize: Theme.fsTitle
                    bottomPadding: 4
                }

                Repeater {
                    model: sec.modelData.rows

                    delegate: Row {
                        id: line
                        required property var modelData
                        width: sec.width
                        spacing: 10

                        Label {
                            width: 150
                            text: line.modelData[0]
                            elide: Text.ElideRight
                            font.pixelSize: Theme.fsSmall
                            font.weight: Font.DemiBold
                        }
                        Label {
                            width: parent.width - 160
                            text: line.modelData[1]
                            elide: Text.ElideRight
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fsSmall
                        }
                    }
                }
            }
        }
    }

    Flickable {
        id: scroller
        anchors.top: tabs.bottom
        anchors.topMargin: 16
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 20
        anchors.rightMargin: 20
        anchors.bottomMargin: 12
        contentWidth: width
        contentHeight: Math.max(leftCol.height, rightCol.height) + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick

        Sections { id: leftCol;  x: 0;                              colWidth: (scroller.width - 24) / 2; sections: root.page.left }
        Sections { id: rightCol; x: (scroller.width - 24) / 2 + 24; colWidth: (scroller.width - 24) / 2; sections: root.page.right }
    }
}
