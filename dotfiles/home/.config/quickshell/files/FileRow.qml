// FileRow.qml  -  one line in the folder: icon, name, size, modified.
//
// Single click selects, double click (or Enter in the window) opens. Hover is
// only a highlight; it never moves the selection by itself, so scrolling with
// the touchpad can't change which file Enter will open.

import QtQuick
import "../core"

Rectangle {
    id: root

    required property var modelData
    required property int index

    property bool selected: false

    signal selectedRequested()
    signal activated()

    readonly property bool isDir: modelData.type === "dir"
    readonly property bool isLink: modelData.link === true

    width: ListView.view ? ListView.view.width : 0
    height: 38
    radius: 10

    color: area.containsMouse ? Theme.fill
         : selected ? Theme.surfaceAlt
         : "transparent"
    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

    scale: area.pressed ? 0.99 : 1
    Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

    Accessible.role: Accessible.ListItem
    Accessible.name: modelData.name + (isDir ? ", folder" : ", file")

    // Selected row: a blue bar on the left, same idea as the launcher and
    // clipboard lists, so the three panels feel like one program.
    Rectangle {
        visible: root.selected
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: 20
        radius: 2
        color: Theme.accent
    }

    Icon {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        name: Format.iconFor(root.modelData.name, root.modelData.type)
        size: 17
        color: root.isDir ? Theme.accent : Theme.textSecondary
    }

    Label {
        anchors.left: glyph.right
        anchors.leftMargin: 11
        anchors.right: sizeLabel.left
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        text: root.modelData.name
        horizontalAlignment: Format.hasArabic(root.modelData.name) ? Text.AlignRight : Text.AlignLeft
        elide: Text.ElideRight
        maximumLineCount: 1
        font.family: Format.hasArabic(root.modelData.name) ? Format.arabicFont : Theme.fontFamily
        font.pixelSize: Theme.fsBody
        font.weight: root.isDir ? Font.DemiBold : Font.Normal
    }

    Label {
        id: sizeLabel
        anchors.right: modifiedLabel.left
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        width: 76
        text: root.isDir ? "—" : Format.size(root.modelData.size)
        horizontalAlignment: Text.AlignRight
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
        font.letterSpacing: 0.1
    }

    Label {
        id: modifiedLabel
        anchors.right: parent.right
        anchors.rightMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        width: 104
        text: Format.when(root.modelData.mtime)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
        font.letterSpacing: 0.1
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.selectedRequested()
        onDoubleClicked: root.activated()
    }
}
