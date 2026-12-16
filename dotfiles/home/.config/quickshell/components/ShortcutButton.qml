// ShortcutButton.qml  -  a round icon button with its name underneath.
// Used for the row of shortcuts in the control center, so everything the
// island can do is one tap away: no keyboard shortcut needed.
//
// Works with pointer / touchpad (tap), and from the keyboard (Tab, then
// Enter or Space).

import QtQuick
import "../core"

Item {
    id: root

    property string icon: ""
    property string label: ""
    signal clicked()

    implicitWidth: 62
    implicitHeight: 62

    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

    Rectangle {
        id: disc
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        width: 40
        height: 40
        radius: 20
        color: area.containsMouse ? Theme.border : Theme.surfaceAlt
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        scale: area.pressed ? 0.93 : 1
        Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

        Icon {
            anchors.centerIn: parent
            name: root.icon
            size: 18
            color: Theme.textPrimary
        }

        // Keyboard focus ring.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border.width: 2
            border.color: Theme.textPrimary
            visible: root.activeFocus
        }
    }

    Label {
        width: parent.width
        anchors.top: disc.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.label
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        color: Theme.textSecondary
        font.pixelSize: Theme.fsCaption - 1
        font.letterSpacing: 0
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.label
}
