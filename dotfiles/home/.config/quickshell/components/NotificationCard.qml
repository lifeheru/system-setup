// NotificationCard.qml  -  one notification popup.
//
// Draws a live Quickshell Notification object (passed in `notification`):
// app name, summary, body (wrapped, never clipped), its action buttons, and a
// close X. Clicking the X or waiting `Notifications.defaultTimeout` closes it.
// Hovering pauses the countdown so you have time to read long ones.

import Quickshell
import QtQuick
import "../core"
import "../services"

Rectangle {
    id: root

    property var notification: null
    readonly property var n: notification

    width: 360
    radius: Theme.radiusLg
    color: Theme.surface
    border.width: 1
    border.color: Theme.border
    implicitHeight: content.implicitHeight + 28

    // Auto-close. The app's requested timeout is intentionally ignored; see
    // services/Notifications.qml. Hovering pauses it.
    Timer {
        id: life
        interval: Notifications.defaultTimeout
        running: true
        onTriggered: Notifications.dismiss(root.n)
    }

    HoverHandler {
        onHoveredChanged: {
            if (hovered) life.stop()
            else life.restart()
        }
    }

    // Clicking the card opens its default/activate action when available;
    // otherwise it just dismisses the notification.
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            const action = Notifications.clickAction(root.n)
            if (action) Notifications.invoke(root.n, action)
            else Notifications.dismiss(root.n)
        }
    }

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 14
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 6

        // ---- Header: bell, app name, close button --------------------------
        Item {
            width: parent.width
            height: 20

            Icon {
                id: glyph
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                name: "bell"
                size: 15
                color: Theme.accent
            }

            Rectangle {
                id: closeBtn
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 22
                height: 22
                radius: 11
                color: closeArea.containsMouse ? Theme.surfaceAlt : "transparent"

                Icon {
                    anchors.centerIn: parent
                    name: "x"
                    size: 12
                    color: Theme.textSecondary
                }

                MouseArea {
                    id: closeArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Notifications.dismiss(root.n)
                }

                Accessible.role: Accessible.Button
                Accessible.name: "Close notification"
            }

            Label {
                anchors.left: glyph.right
                anchors.leftMargin: 7
                anchors.right: closeBtn.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter
                text: (root.n && root.n.appName !== "") ? root.n.appName : "Notification"
                color: Theme.textSecondary
                font.pixelSize: Theme.fsCaption
                font.letterSpacing: 0.2
                elide: Text.ElideRight
            }
        }

        // ---- Summary -------------------------------------------------------
        Label {
            width: parent.width
            visible: text !== ""
            text: root.n ? root.n.summary : ""
            wrapMode: Text.Wrap
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fsBody
        }

        // ---- Body (markup allowed, always wrapped) -------------------------
        Label {
            width: parent.width
            visible: text !== ""
            text: root.n ? root.n.body : ""
            textFormat: Text.StyledText
            wrapMode: Text.Wrap
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
        }

        // ---- Action buttons ------------------------------------------------
        Row {
            width: parent.width
            spacing: 6
            visible: root.n && root.n.actions && root.n.actions.length > 0

            Repeater {
                model: root.n ? root.n.actions : []

                delegate: ActionButton {
                    required property var modelData
                    readonly property bool isDefault: modelData.identifier === "default"
                    // Some apps (Chromium) send the default action with an
                    // empty label; give it one.
                    text: modelData.text !== "" ? modelData.text : (isDefault ? "Open" : "Action")
                    kind: isDefault ? "primary" : "normal"
                    onClicked: Notifications.invoke(root.n, modelData)
                }
            }
        }
    }

    // If the app withdraws the notification itself, drop the popup.
    Connections {
        target: root.n
        function onClosed() { if (root.n) Notifications.forget(root.n) }
    }
}
