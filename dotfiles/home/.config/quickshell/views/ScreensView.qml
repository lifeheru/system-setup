// ScreensView.qml  -  which monitor the island lives on.
//
//   click a monitor    the island moves there and stays (it is remembered)
//   Follow me          the island follows whichever monitor you're working on
//
// The monitors are the ones Quickshell can see (see them in a terminal with
// `hyprctl monitors`). The logic is in services/Screens.qml.
// Keyboard: SUPER + SHIFT + I sends the island to the next monitor.

import Quickshell
import QtQuick
import "../core"
import "../components"
import "../services"

Page {
    id: root

    signal closeRequested()

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 8

        Row {
            spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; name: "monitor"; size: 18; color: Theme.textSecondary }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Move the island to..."
                font.pixelSize: Theme.fsTitle
                font.weight: Font.DemiBold
            }
        }

        Item { width: 1; height: 4 }

        Repeater {
            model: Quickshell.screens

            delegate: Rectangle {
                id: row
                required property var modelData

                readonly property bool here: Screens.current !== null && Screens.current.name === modelData.name
                readonly property bool isLaptop: modelData.name.indexOf("eDP") === 0

                width: parent.width
                height: 52
                radius: 14
                color: here ? Theme.surfaceAlt : (area.containsMouse ? Theme.surface : "transparent")
                scale: area.pressed ? 0.98 : 1
                Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

                Rectangle {
                    visible: row.here
                    anchors.left: parent.left
                    anchors.leftMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; height: 24; radius: 2
                    color: Theme.accent
                }

                Rectangle {
                    id: tile
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 10
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.separator
                    Icon { anchors.centerIn: parent; name: row.isLaptop ? "laptop" : "monitor"; size: 17
                           color: Theme.textSecondary }
                }

                Column {
                    anchors.left: tile.right
                    anchors.leftMargin: 12
                    anchors.right: mark.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Label {
                        width: parent.width
                        text: (row.isLaptop ? "Laptop screen" : "Monitor") + "  ·  " + row.modelData.name
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                    }
                    Label {
                        width: parent.width
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsSmall
                        text: row.modelData.width + " x " + row.modelData.height
                              + (row.here ? (Screens.following ? "  ·  island is here (following you)" : "  ·  island is here") : "")
                    }
                }

                Icon {
                    id: mark
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    visible: row.here
                    name: "check"
                    size: 16
                    color: Theme.accent
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Screens.choose(row.modelData.name)
                }

                Accessible.role: Accessible.RadioButton
                Accessible.name: "Move the island to " + row.modelData.name
                Accessible.checked: row.here
            }
        }

        // "Follow me" row
        Item {
            width: parent.width
            height: 46

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                height: 1
                color: Theme.separator
            }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1
                Label { text: "Follow me"; font.weight: Font.DemiBold }
                Label { text: "The island goes where you work"
                        color: Theme.textSecondary; font.pixelSize: Theme.fsSmall }
            }

            Switch {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: Screens.following
                accessibleName: "Follow me"
                onToggled: (value) => Screens.choose(value ? "follow" : (Screens.current ? Screens.current.name : ""))
            }
        }
    }
}
