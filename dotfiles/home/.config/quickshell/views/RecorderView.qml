// RecorderView.qml  -  screen recording panel.
//
//   Full screen / Region   what to record (Region: drag a box on screen)
//   System audio           also record what's playing through your speakers
//   Start / Stop           the big button; the panel closes when you start,
//                          so it isn't in the way (or in the video)
//
// While recording, the resting pill shows a red dot and the time. Open this
// panel again (control center -> Record, or the keybind) and press Stop.
// Everything here is a click / tap, so it works with a touchpad.
//
// The recording itself is in Recorder.qml + tools/record.sh.

import Quickshell
import QtQuick
import "../core"
import "../services"

Page {
    id: root

    signal closeRequested()

    readonly property bool busy: Recorder.phase !== "idle"

    onActiveChanged: { if (active) Recorder.check() }

    function primary() {
        if (Recorder.phase === "idle") {
            Recorder.start()
        } else {
            Recorder.stop()
        }
        root.closeRequested()
    }

    // Enter / Space press the big button.
    focus: active
    Keys.onReturnPressed: root.primary()
    Keys.onEnterPressed: root.primary()
    Keys.onSpacePressed: root.primary()

    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // ---- Title + status -----------------------------------------------
        Item {
            width: parent.width
            height: 20

            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8
                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "video"
                    size: 18
                    color: Theme.textSecondary
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Screen recording"
                    font.pixelSize: Theme.fsTitle
                    font.weight: Font.DemiBold
                }
            }

            Label {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Recorder.phase === "recording" ? "Recording  " + Recorder.elapsedText
                    : Recorder.phase === "selecting" ? "Select a region"
                    : Recorder.phase === "starting"  ? "Starting..."
                    : Recorder.phase === "stopping"  ? "Saving..."
                    : ""
                color: Theme.textSecondary
                font.pixelSize: Theme.fsSmall
                font.letterSpacing: 0.2
            }
        }

        // ---- Full screen / Region -----------------------------------------
        Rectangle {
            width: parent.width
            height: 40
            radius: Theme.radiusMd
            color: Theme.surfaceAlt

            Row {
                anchors.fill: parent
                anchors.margins: 4
                spacing: 4

                Repeater {
                    model: [
                        { key: "screen", label: "Full screen" },
                        { key: "region", label: "Region" }
                    ]

                    delegate: Rectangle {
                        id: seg
                        required property var modelData
                        readonly property bool chosen: Recorder.mode === modelData.key

                        width: (parent.width - parent.spacing) / 2
                        height: parent.height
                        radius: Theme.radiusMd - 3
                        color: chosen ? Theme.accentFill
                             : segArea.containsMouse && !root.busy ? Theme.border : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

                        Label {
                            anchors.centerIn: parent
                            text: seg.modelData.label
                            color: seg.chosen ? Theme.accentText
                                 : root.busy ? Theme.textSecondary : Theme.textPrimary
                            font.weight: Font.DemiBold
                        }

                        MouseArea {
                            id: segArea
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !root.busy
                            cursorShape: Qt.PointingHandCursor
                            onClicked: { Recorder.mode = seg.modelData.key; Recorder.check() }
                        }

                        Accessible.role: Accessible.RadioButton
                        Accessible.name: seg.modelData.label
                    }
                }
            }
        }

        // ---- System audio switch ------------------------------------------
        Item {
            width: parent.width
            height: 28

            Label {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: "System audio"
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Recorder.audio ? "On" : "Off"
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsSmall
                }

                // The switch.
                Rectangle {
                    id: track
                    anchors.verticalCenter: parent.verticalCenter
                    width: 44
                    height: 26
                    radius: 13
                    color: Recorder.audio ? Theme.accentFill : Theme.surfaceAlt
                    Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

                    Rectangle {
                        width: 20
                        height: 20
                        radius: 10
                        y: 3
                        x: Recorder.audio ? parent.width - width - 3 : 3
                        color: Recorder.audio ? Theme.accentText : Theme.textSecondary
                        Behavior on x { enabled: !Theme.reducedMotion; Spring { epsilon: 0.05 } }
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: !root.busy
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Recorder.audio = !Recorder.audio
                    }

                    Accessible.role: Accessible.CheckBox
                    Accessible.name: "Record system audio"
                    Accessible.checked: Recorder.audio
                }
            }
        }

        // ---- The big button -----------------------------------------------
        Rectangle {
            id: big
            width: parent.width
            height: 48
            radius: Theme.radiusLg

            readonly property bool stopping: Recorder.phase === "stopping"
            readonly property bool canStart: Recorder.phase === "idle" && !Recorder.toolsMissing

            color: stopping || (Recorder.phase === "idle" && Recorder.toolsMissing) ? Theme.surfaceAlt
                 : Recorder.phase === "idle" ? (bigArea.containsMouse ? Theme.accentHover : Theme.accentFill)
                 : Theme.dangerFill
            Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

            scale: bigArea.pressed ? 0.98 : 1
            Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

            readonly property color fg: (stopping || (Recorder.phase === "idle" && Recorder.toolsMissing))
                                        ? Theme.textSecondary : Theme.accentText

            Row {
                anchors.centerIn: parent
                spacing: 8

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: Recorder.phase === "idle" ? "circle" : "square"
                    size: 16
                    color: big.fg
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    color: big.fg
                    font.weight: Font.DemiBold
                    text: Recorder.phase === "idle" ? "Start recording"
                        : Recorder.phase === "recording" ? "Stop recording"
                        : Recorder.phase === "stopping" ? "Saving..."
                        : "Cancel"
                }
            }

            MouseArea {
                id: bigArea
                anchors.fill: parent
                hoverEnabled: true
                enabled: !big.stopping && !(Recorder.phase === "idle" && Recorder.toolsMissing)
                cursorShape: Qt.PointingHandCursor
                onClicked: root.primary()
            }

            Accessible.role: Accessible.Button
            Accessible.name: Recorder.phase === "idle" ? "Start recording" : "Stop recording"
        }

        // ---- Footer: where it goes / what's missing -------------------------
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            color: Theme.textSecondary
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.2
            text: Recorder.toolsMissing
                  ? (Recorder.mode === "region" ? "Needs wf-recorder and slurp installed"
                                                : "Needs wf-recorder installed")
                  : "Saved to ~/Videos/Recordings"
        }
    }
}
