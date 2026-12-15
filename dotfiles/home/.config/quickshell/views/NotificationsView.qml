// NotificationsView.qml  -  the notification history panel in the island.
//
// Shows the notifications that have already popped up (or arrived while
// Do Not Disturb was on), newest first. Clear them here; toggle Do Not Disturb
// here too. The daemon itself lives in services/Notifications.qml.

import Quickshell
import QtQuick
import "../core"
import "../components"
import "../services"

Page {
    id: root

    signal closeRequested()

    Item {
        anchors.fill: parent
        anchors.margins: 16

        // ---- Header --------------------------------------------------------
        Item {
            id: header
            width: parent.width
            height: 24

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "bell"
                    size: 18
                    color: Theme.textSecondary
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Notifications"
                    font.pixelSize: Theme.fsTitle
                    font.weight: Font.DemiBold
                }
            }

            ActionButton {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: "Clear"
                icon: "trash"
                enabled: Notifications.historyCount > 0
                onClicked: Notifications.clearHistory()
            }
        }

        // ---- Do not disturb ------------------------------------------------
        Rectangle {
            id: dndRow
            anchors.top: header.bottom
            anchors.topMargin: 10
            width: parent.width
            height: 38
            radius: Theme.radiusMd
            color: dndArea.containsMouse ? Theme.surfaceAlt : Theme.surface
            border.width: 1
            border.color: Theme.border

            Row {
                anchors.left: parent.left
                anchors.leftMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: Notifications.dnd ? "bell-off" : "bell"
                    size: 16
                    color: Notifications.dnd ? Theme.accent : Theme.textSecondary
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 0

                    Label {
                        text: "Mute notifications"
                        font.pixelSize: Theme.fsSmall
                        font.weight: Font.DemiBold
                    }

                    Label {
                        text: Notifications.dnd ? "Muted" : "On"
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsCaption
                    }
                }
            }

            Switch {
                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                checked: Notifications.dnd
                showText: false
                accessibleName: "Mute notifications"
                onToggled: (value) => Notifications.setDnd(value)
            }

            MouseArea {
                id: dndArea
                anchors.fill: parent
                anchors.rightMargin: 54
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Notifications.toggleDnd()
            }
        }

        // ---- History list --------------------------------------------------
        ListView {
            id: list
            anchors.top: dndRow.bottom
            anchors.topMargin: 8
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            clip: true
            spacing: 4
            model: Notifications.history

            delegate: Rectangle {
                id: row
                required property var modelData

                width: list.width
                height: rowContent.implicitHeight + 16
                radius: Theme.radiusMd
                color: area.containsMouse ? Theme.surfaceAlt : "transparent"

                Column {
                    id: rowContent
                    anchors.left: parent.left
                    anchors.leftMargin: 10
                    anchors.right: parent.right
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    Row {
                        width: parent.width
                        spacing: 6

                        Label {
                            id: appLabel
                            width: parent.width - timeLabel.width - parent.spacing
                            text: modelData.appName !== "" ? modelData.appName : "Notification"
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fsCaption
                            elide: Text.ElideRight
                        }

                        Label {
                            id: timeLabel
                            text: Qt.formatTime(new Date(modelData.time), "HH:mm")
                            color: Theme.textSecondary
                            font.pixelSize: Theme.fsCaption
                        }
                    }

                    Label {
                        width: parent.width
                        text: modelData.summary
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                        font.pixelSize: Theme.fsSmall
                    }

                    Label {
                        width: parent.width
                        visible: text !== ""
                        text: modelData.body
                        elide: Text.ElideRight
                        maximumLineCount: 2
                        wrapMode: Text.Wrap
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsCaption
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }

        Label {
            anchors.centerIn: list
            visible: Notifications.historyCount === 0
            text: "No notifications yet"
            color: Theme.textSecondary
        }
    }
}
