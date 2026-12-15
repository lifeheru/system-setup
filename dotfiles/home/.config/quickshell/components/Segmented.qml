// Segmented.qml  -  a row of choices where exactly one is selected
// (like "Full screen | Region" or "Wi-Fi | Bluetooth").
//
//   Segmented {
//       options: [ { key: "screen", label: "Full screen" }, { key: "region", label: "Region" } ]
//       current: "screen"
//       onPicked: (key) => ...
//   }
//
// The chosen segment is filled with the accent colour AND is the only one with
// bold dark text, so it never relies on colour alone. Each option may also have
// an `icon` (a name from core/Icons.qml).

import QtQuick
import "../core"

Rectangle {
    id: root

    property var options: []
    property string current: ""
    property bool interactive: true
    signal picked(string key)

    height: 40
    radius: Theme.radiusMd
    color: Theme.surfaceAlt

    Row {
        anchors.fill: parent
        anchors.margins: 4
        spacing: 4

        Repeater {
            model: root.options

            delegate: Rectangle {
                id: seg
                required property var modelData
                readonly property bool chosen: root.current === modelData.key

                width: (parent.width - parent.spacing * (root.options.length - 1)) / root.options.length
                height: parent.height
                radius: Theme.radiusMd - 3
                color: chosen ? Theme.accentFill
                     : (area.containsMouse && root.interactive) ? Theme.border : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

                Row {
                    anchors.centerIn: parent
                    spacing: 7

                    Icon {
                        visible: !!seg.modelData.icon
                        anchors.verticalCenter: parent.verticalCenter
                        name: seg.modelData.icon || ""
                        size: 15
                        color: seg.chosen ? Theme.accentText
                             : root.interactive ? Theme.textPrimary : Theme.textSecondary
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: seg.modelData.label
                        color: seg.chosen ? Theme.accentText
                             : root.interactive ? Theme.textPrimary : Theme.textSecondary
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.interactive
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.picked(seg.modelData.key)
                }

                Accessible.role: Accessible.RadioButton
                Accessible.name: seg.modelData.label
                Accessible.checked: seg.chosen
            }
        }
    }
}
