// SliderBar.qml  -  the Display / Sound bars.
//
// `value` goes from 0 to 1. When you drag, we announce `moved(newValue)`;
// whoever uses this slider decides what that means (set volume, set brightness).
//
// DIRECT MANIPULATION: while the pointer is down the fill follows it EXACTLY,
// no animation lag. Only when the value changes from somewhere else (a volume
// key, the arrow keys) does it spring.
//
// Keyboard: Tab to focus, Left/Right change the value by 5%.

import QtQuick
import "../core"

Item {
    id: root

    property real value: 0
    property string icon: ""        // drawn at the left end of the bar
    property string label: ""       // accessible name, e.g. "Volume"
    signal moved(real value)

    height: 44
    activeFocusOnTab: true

    Keys.onLeftPressed:  if (enabled) root.moved(Math.max(0, root.value - 0.05))
    Keys.onRightPressed: if (enabled) root.moved(Math.min(1, root.value + 0.05))

    Accessible.role: Accessible.Slider
    Accessible.name: root.label

    Rectangle {
        id: track
        anchors.fill: parent
        radius: height / 2
        color: Theme.surfaceAlt
        clip: true

        Rectangle {
            id: fill
            height: parent.height
            radius: height / 2
            color: root.enabled ? Theme.accentFill : Theme.border

            // Never narrower than its own height, so at 0% you still see a
            // round "cap" instead of nothing (and the icon always sits on it).
            width: Math.max(height, track.width * root.value)

            // No animation while dragging = pointer and fill stay glued.
            Behavior on width {
                enabled: !area.pressed && !Theme.reducedMotion
                Spring {}
            }
        }
    }

    Icon {
        visible: root.icon !== ""
        anchors.left: parent.left
        anchors.leftMargin: 13
        anchors.verticalCenter: parent.verticalCenter
        name: root.icon
        size: 18
        color: root.enabled ? Theme.accentText : Theme.textSecondary
    }

    // Focus ring, drawn on top.
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.textPrimary
        visible: root.activeFocus
    }

    MouseArea {
        id: area
        anchors.fill: parent
        enabled: root.enabled

        // Turn an x position into a 0..1 value and announce it.
        function update(x) {
            root.moved(Math.max(0, Math.min(1, x / width)))
        }

        onPressed: (mouse) => update(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) update(mouse.x) }
    }
}
