// Switch.qml  -  an on/off switch. Also writes "On" / "Off" next to it, so the
// state is never shown by colour alone.
//
//   Switch { checked: someValue; onToggled: (value) => someValue = value }

import QtQuick
import "../core"

Row {
    id: root

    property bool checked: false
    property bool interactive: true
    property bool showText: true
    property string accessibleName: ""
    signal toggled(bool value)

    spacing: 10

    Label {
        visible: root.showText
        anchors.verticalCenter: parent.verticalCenter
        text: root.checked ? "On" : "Off"
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
    }

    Rectangle {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 26
        radius: 13
        color: root.checked ? Theme.accentFill : Theme.surfaceAlt
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        Rectangle {
            width: 20
            height: 20
            radius: 10
            y: 3
            x: root.checked ? parent.width - width - 3 : 3
            color: root.checked ? Theme.accentText : Theme.textSecondary
            Behavior on x { enabled: !Theme.reducedMotion; Spring { epsilon: 0.05 } }
        }

        MouseArea {
            anchors.fill: parent
            enabled: root.interactive
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.checked)
        }

        activeFocusOnTab: true
        Keys.onSpacePressed: if (root.interactive) root.toggled(!root.checked)
        Keys.onReturnPressed: if (root.interactive) root.toggled(!root.checked)

        // Keyboard focus ring.
        Rectangle {
            anchors.fill: parent
            anchors.margins: -2
            radius: height / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.textPrimary
            visible: track.activeFocus
        }

        Accessible.role: Accessible.CheckBox
        Accessible.name: root.accessibleName
        Accessible.checked: root.checked
    }
}
