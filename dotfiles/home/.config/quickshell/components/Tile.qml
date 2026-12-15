// Tile.qml  -  a toggle button like "Wi-Fi" or "Bluetooth".
// Lit up with the accent colour when `on` is true. State is ALSO written out
// in the subtitle ("On"/"Off"), so it never relies on colour alone.
//
// With `hasDetails: true` a chevron (>) appears on the right. Tapping it opens
// a bigger panel for that thing (for example the Wi-Fi network list), while
// tapping the rest of the tile still just switches it on or off.
//
// Keyboard: Tab to reach it, Enter or Space to toggle. A ring shows focus.

import QtQuick
import "../core"

Rectangle {
    id: tile

    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property bool on: false

    property bool hasDetails: false
    signal clicked()
    signal detailsRequested()

    height: 64
    radius: Theme.radiusLg

    color: {
        if (!enabled) return Theme.surfaceAlt
        if (on)       return area.containsMouse ? Theme.accentHover : Theme.accentFill
        return area.containsMouse ? Theme.border : Theme.surfaceAlt
    }
    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

    // Responds the instant you PRESS, not when you let go.
    scale: area.pressed ? 0.96 : 1
    Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

    activeFocusOnTab: true
    Keys.onReturnPressed: tile.clicked()
    Keys.onEnterPressed: tile.clicked()
    Keys.onSpacePressed: tile.clicked()

    readonly property color fg: !enabled ? Theme.textSecondary
                                         : on ? Theme.accentText : Theme.textPrimary
    readonly property color fgDim: !enabled ? Theme.textSecondary
                                            : on ? Theme.accentText : Theme.textSecondary

    Icon {
        id: glyph
        anchors.left: parent.left
        anchors.leftMargin: 16
        anchors.verticalCenter: parent.verticalCenter
        name: tile.icon
        size: 20
        color: tile.fg
    }

    Column {
        anchors.left: glyph.right
        anchors.leftMargin: 10
        anchors.right: parent.right
        anchors.rightMargin: tile.hasDetails ? 44 : 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Label {
            width: parent.width
            text: tile.title
            elide: Text.ElideRight
            color: tile.fg
            font.weight: Font.DemiBold
        }

        Label {
            width: parent.width
            text: tile.subtitle
            elide: Text.ElideRight
            color: tile.fgDim
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.2
        }
    }

    // The "details" chevron (only when hasDetails).
    Rectangle {
        id: chevron
        visible: tile.hasDetails
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: 40
        radius: tile.radius
        color: chevronArea.containsMouse ? Qt.rgba(0, 0, 0, 0.18) : "transparent"

        Icon {
            anchors.centerIn: parent
            name: "chevron-right"
            size: 18
            color: tile.fg
        }

        MouseArea {
            id: chevronArea
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tile.detailsRequested()
        }

        Accessible.role: Accessible.Button
        Accessible.name: "Open " + tile.title + " settings"
    }

    // Focus ring, drawn on top.
    Rectangle {
        anchors.fill: parent
        radius: tile.radius
        color: "transparent"
        border.width: 2
        border.color: Theme.textPrimary
        visible: tile.activeFocus
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onClicked: tile.clicked()
    }

    Accessible.role: Accessible.Button
    Accessible.name: tile.title + ", " + tile.subtitle
}
