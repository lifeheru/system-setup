// ScreenshotView.qml  -  take a screenshot with the pointer / touchpad.
//
//   Region    drag a box on screen
//   Screen    the monitor you're working on
//   Window    the window that has focus
//   Wait      Now / 3 s / 5 s before it is taken (open a menu first!)
//
// The picture is saved in ~/Pictures/Screenshots AND copied to the clipboard.
// The panel closes first so it isn't in the picture. The work is done by
// tools/screenshot.sh. On a keyboard: SUPER + SHIFT + P (region),
// SUPER + CTRL + P (screen), SUPER + ALT + P (window).

import Quickshell
import QtQuick
import "../core"
import "../components"

Page {
    id: root

    signal closeRequested()

    property int wait: 1        // seconds; "Now" still waits 1 s so the island can leave

    readonly property string script:
        Quickshell.env("HOME") + "/.config/quickshell/tools/screenshot.sh"

    function take(mode) {
        Quickshell.execDetached(["sh", root.script, mode, String(root.wait)])
        root.closeRequested()
    }

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        Row {
            spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "camera"; size: 18; color: Theme.textSecondary }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Screenshot"
                font.pixelSize: Theme.fsTitle
                font.weight: Font.DemiBold
            }
        }

        Row {
            width: parent.width
            spacing: 10

            Repeater {
                model: [
                    { key: "region", label: "Region", icon: "crop" },
                    { key: "screen", label: "Screen", icon: "monitor" },
                    { key: "window", label: "Window", icon: "app-window" }
                ]

                delegate: Rectangle {
                    id: card
                    required property var modelData
                    width: (parent.width - parent.spacing * 2) / 3
                    height: 78
                    radius: Theme.radiusLg
                    color: area.containsMouse ? Theme.border : Theme.surfaceAlt
                    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }
                    scale: area.pressed ? 0.96 : 1
                    Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

                    Column {
                        anchors.centerIn: parent
                        spacing: 8
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; name: card.modelData.icon; size: 22
                               color: Theme.textPrimary }
                        Label { anchors.horizontalCenter: parent.horizontalCenter; text: card.modelData.label
                                font.weight: Font.DemiBold; font.pixelSize: Theme.fsSmall + 1 }
                    }

                    activeFocusOnTab: true
                    Keys.onReturnPressed: root.take(card.modelData.key)
                    Keys.onSpacePressed: root.take(card.modelData.key)
                    Rectangle {
                        anchors.fill: parent; radius: card.radius; color: "transparent"
                        border.width: 2; border.color: Theme.textPrimary; visible: card.activeFocus
                    }

                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.take(card.modelData.key)
                    }

                    Accessible.role: Accessible.Button
                    Accessible.name: "Take a " + card.modelData.label.toLowerCase() + " screenshot"
                }
            }
        }

        Row {
            width: parent.width
            spacing: 12

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Wait"
                color: Theme.textSecondary
                font.pixelSize: Theme.fsSmall
            }

            Segmented {
                width: parent.width - 50
                height: 34
                options: [
                    { key: "1", label: "Now" },
                    { key: "3", label: "3 s" },
                    { key: "5", label: "5 s" }
                ]
                current: String(root.wait)
                onPicked: (key) => root.wait = parseInt(key)
            }
        }

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            color: Theme.textSecondary
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.2
            text: "Saved in Pictures/Screenshots and copied to the clipboard"
        }
    }
}
