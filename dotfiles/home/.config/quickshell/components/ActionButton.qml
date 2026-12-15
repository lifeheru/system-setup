// ActionButton.qml  -  a normal button with an optional icon.
//
//   ActionButton { text: "Connect"; icon: "wifi"; kind: "primary"; onClicked: ... }
//
// kind: "primary" (accent fill: the main action)
//       "normal"  (grey)
//       "danger"  (red: forget, delete)

import QtQuick
import "../core"

Rectangle {
    id: root

    property string text: ""
    property string icon: ""
    property string kind: "normal"
    signal clicked()

    readonly property bool isPrimary: kind === "primary"
    readonly property bool isDanger: kind === "danger"

    implicitWidth: content.implicitWidth + 28
    implicitHeight: 36
    height: implicitHeight
    radius: 12

    color: !enabled ? Theme.surfaceAlt
         : isPrimary ? (area.containsMouse ? Theme.accentHover : Theme.accentFill)
         : isDanger  ? (area.containsMouse ? Theme.dangerFill : Theme.surfaceAlt)
         : (area.containsMouse ? Theme.border : Theme.surfaceAlt)
    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

    readonly property color fg: !enabled ? Theme.textSecondary
        : isPrimary ? Theme.accentText
        : (isDanger && area.containsMouse) ? Theme.accentText
        : isDanger ? Theme.dangerText
        : Theme.textPrimary

    scale: area.pressed ? 0.96 : 1
    Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

    activeFocusOnTab: true
    Keys.onReturnPressed: if (enabled) root.clicked()
    Keys.onSpacePressed: if (enabled) root.clicked()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 7

        Icon {
            visible: root.icon !== ""
            anchors.verticalCenter: parent.verticalCenter
            name: root.icon
            size: 15
            color: root.fg
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: root.text
            color: root.fg
            font.weight: Font.DemiBold
            font.pixelSize: Theme.fsSmall + 1
        }
    }

    // Keyboard focus ring.
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: 2
        border.color: Theme.textPrimary
        visible: root.activeFocus
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: root.text
}
