// ToolbarButton.qml  -  a small round button with one icon.
//
// Used for back / forward / up in the header and for new folder / rename /
// trash in the footer. The label is only for screen readers.

import QtQuick
import "../core"

Rectangle {
    id: root

    property string icon: ""
    property string label: ""
    property int glyphSize: 17

    signal clicked()

    implicitWidth: 30
    implicitHeight: 30
    radius: width / 2

    color: area.containsMouse && root.enabled ? Theme.surfaceAlt : "transparent"
    opacity: root.enabled ? 1 : 0.32
    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

    Icon {
        anchors.centerIn: parent
        name: root.icon
        size: root.glyphSize
        color: Theme.textPrimary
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
    Accessible.name: root.label
}
