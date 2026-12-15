// PowerView.qml  -  power menu.
//
// Five round buttons. The selected one fills with the accent colour and its
// name appears underneath; the others stay dark. Hover or Left/Right (or H / L) to move,
// Enter / Space / click to use, Escape to close.
//
// Safe actions (Sleep, Lock) run at once. Destructive ones (Exit, Reboot, Off)
// need a SECOND press: the button turns red and the label says what will
// happen, so it never relies on colour alone. Moving to another button
// cancels it.
//
// Commands used (change them here if your setup differs):
//   Sleep  -> systemctl suspend
//   Exit   -> hyprshutdown, or hyprctl dispatch hl.dsp.exit()  (logs you out of
//             Hyprland; the old plain `hyprctl dispatch exit` does nothing when
//             Hyprland uses the Lua config)
//   Lock   -> hyprlock                   (swap for your locker)
//   Reboot -> systemctl reboot
//   Off    -> systemctl poweroff

import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Page {
    id: root

    signal closeRequested()

    property int pending: -1          // which button is waiting for confirmation (-1 = none)
    property int selected: 2          // start on Lock, like the reference
    property string uptimeText: ""

    readonly property var actions: [
        { label: "Sleep",  icon: "moon",      cmd: ["systemctl", "suspend"],        confirm: false },
        { label: "Exit",   icon: "log-out",   cmd: ["sh", "-c", "if command -v hyprshutdown >/dev/null 2>&1; then hyprshutdown; else hyprctl dispatch 'hl.dsp.exit()' || hyprctl dispatch exit; fi"], confirm: true  },
        { label: "Lock",   icon: "lock",      cmd: ["hyprlock"],                    confirm: false },
        { label: "Reboot", icon: "rotate-cw", cmd: ["systemctl", "reboot"],         confirm: true  },
        { label: "Off",    icon: "power",     cmd: ["systemctl", "poweroff"],       confirm: true  }
    ]

    // Island.qml calls this when the power menu opens, so the keys work at once.
    function grabFocus() {
        root.selected = 2
        root.forceActiveFocus()
    }

    // Every time we open: forget any half-finished confirmation, refresh uptime.
    onActiveChanged: {
        pending = -1
        if (active) uptime.running = true
    }

    // Moving off an armed button disarms it.
    onSelectedChanged: { if (pending !== selected) pending = -1 }

    function trigger(i) {
        const action = actions[i]

        // First press on a destructive action only arms it.
        if (action.confirm && pending !== i) {
            pending = i
            return
        }

        pending = -1
        Quickshell.execDetached(action.cmd)
        root.closeRequested()
    }

    Keys.onLeftPressed:   root.selected = (root.selected + actions.length - 1) % actions.length
    Keys.onRightPressed:  root.selected = (root.selected + 1) % actions.length

    // No arrow keys (60% keyboard)? H = left, L = right (or Tab / Shift + Tab).
    Keys.onPressed: (event) => {
        if (event.key === Qt.Key_H || event.key === Qt.Key_Backtab) {
            root.selected = (root.selected + actions.length - 1) % actions.length; event.accepted = true
        } else if (event.key === Qt.Key_L || event.key === Qt.Key_Tab) {
            root.selected = (root.selected + 1) % actions.length; event.accepted = true
        }
    }
    Keys.onReturnPressed: root.trigger(root.selected)
    Keys.onEnterPressed:  root.trigger(root.selected)
    Keys.onSpacePressed:  root.trigger(root.selected)

    // /proc/uptime looks like "12345.67 98765.43"; the first number is seconds.
    Process {
        id: uptime
        command: ["cat", "/proc/uptime"]
        stdout: StdioCollector {
            onStreamFinished: {
                const seconds = parseFloat(this.text.split(" ")[0])
                if (isNaN(seconds)) return
                const hours = Math.floor(seconds / 3600)
                const minutes = Math.floor((seconds % 3600) / 60)
                root.uptimeText = "Up " + hours + " h " + minutes + " min"
            }
        }
    }

    // ---- Uptime (top) -----------------------------------------------------
    Label {
        anchors.top: parent.top
        anchors.topMargin: 23
        anchors.horizontalCenter: parent.horizontalCenter
        height: 16
        text: root.uptimeText
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
        font.letterSpacing: 0.2
    }

    // ---- The round buttons ------------------------------------------------
    Row {
        id: buttons
        anchors.top: parent.top
        anchors.topMargin: 55
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 17

        // Repeater stamps out one button per entry in `actions`.
        Repeater {
            model: root.actions

            // A fixed 44px slot, so the row never shifts when one grows.
            delegate: Item {
                id: slot
                required property var modelData
                required property int index

                readonly property bool chosen: root.selected === index
                readonly property bool armed: root.pending === index

                width: 44
                height: 44

                Rectangle {
                    id: disc
                    anchors.centerIn: parent
                    width: slot.chosen ? 44 : 40
                    height: width
                    radius: width / 2

                    color: slot.armed ? Theme.dangerFill
                         : slot.chosen ? Theme.accentFill
                         : Theme.surfaceAlt

                    Behavior on width  { enabled: !Theme.reducedMotion; Spring { epsilon: 0.05 } }
                    Behavior on color  { ColorAnimation { duration: Theme.fadeMs } }

                    scale: area.pressed ? 0.93 : 1
                    Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

                    Icon {
                        anchors.centerIn: parent
                        name: slot.modelData.icon
                        size: 18
                        // Dark icon on the filled button, light on the dark ones.
                        color: (slot.armed || slot.chosen) ? Theme.accentText : Theme.textPrimary
                    }
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.selected = slot.index
                    onClicked: root.trigger(slot.index)
                }

                Accessible.role: Accessible.Button
                Accessible.name: slot.modelData.label
            }
        }
    }

    // ---- Name of the selected button (bottom) ----------------------------
    Label {
        anchors.top: parent.top
        anchors.topMargin: 111
        anchors.horizontalCenter: parent.horizontalCenter
        height: 16
        text: root.pending >= 0
              ? "Press again to " + root.actions[root.pending].label.toLowerCase()
              : root.actions[root.selected].label
        color: Theme.textPrimary
        font.pixelSize: Theme.fsSmall
        font.weight: Font.DemiBold
        font.letterSpacing: 0.2
    }
}
