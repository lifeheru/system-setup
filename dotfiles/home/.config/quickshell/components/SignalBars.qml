// SignalBars.qml  -  four little bars showing how strong a Wi-Fi signal is.
// `percent` is 0..100. The percentage is also written next to it by the list,
// so strength is never shown by the bars alone.

import QtQuick
import "../core"

Row {
    id: root

    property int percent: 0
    property color filled: Theme.textPrimary

    // 0..4 bars lit
    readonly property int level: percent >= 75 ? 4 : percent >= 50 ? 3 : percent >= 25 ? 2 : percent > 0 ? 1 : 0

    spacing: 2
    height: 14

    Repeater {
        model: 4

        Rectangle {
            required property int index
            width: 3
            height: 5 + index * 3
            anchors.bottom: parent.bottom
            radius: 1
            color: index < root.level ? root.filled : Theme.border
        }
    }
}
