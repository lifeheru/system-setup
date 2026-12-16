// ClockView.qml  -  what the island shows when it's resting: the time.
//
//   left click   -> opens the control center
//   right click  -> opens the app launcher
//   middle click -> opens the system tray
//
// (Those clicks are announced with `signal`s. This file doesn't know what
// "opening" means, Island.qml listens and decides. Keeping views ignorant of
// each other makes them easy to change.)

import Quickshell
import QtQuick
import "../core"
import "../services"

Page {
    id: root

    signal clicked()
    signal rightClicked()
    signal middleClicked()

    // Island.qml reads this to shrink slightly while the pill is pressed.
    readonly property bool pressed: area.pressed

    // SystemClock gives us the current time and updates itself.
    // Minutes precision = it only wakes up once a minute (saves battery).
    SystemClock {
        id: clock
        precision: Settings.get("clockShowSeconds", false) ? SystemClock.Seconds : SystemClock.Minutes
    }

    // While a screen recording runs, the pill shows a red dot and the elapsed
    // time instead of the clock (the words are there too, never colour alone).
    Row {
        anchors.centerIn: parent
        spacing: 7

        Rectangle {
            visible: Recorder.phase === "recording"
            anchors.verticalCenter: parent.verticalCenter
            width: 8
            height: 8
            radius: 4
            color: Theme.danger
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter

            // "HH:mm" = 24-hour. For 12-hour with AM/PM use "h:mm AP".
            text: Recorder.phase === "recording" ? Recorder.elapsedText
                : Recorder.phase === "selecting" ? "Select..."
                : Recorder.phase === "starting"  ? "Starting..."
                : Recorder.phase === "stopping"  ? "Saving..."
                : Qt.formatDateTime(clock.date, Settings.get("clock24h", true)\n                    ? (Settings.get("clockShowSeconds", false) ? "HH:mm:ss" : "HH:mm")\n                    : (Settings.get("clockShowSeconds", false) ? "h:mm:ss AP" : "h:mm AP"))

            font.pixelSize: Theme.fsTitle
            font.weight: Font.Medium
            // Small text gets slightly POSITIVE letter spacing.
            font.letterSpacing: 0.3
        }
    }

    MouseArea {
        id: area
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton)
                root.rightClicked()
            else if (mouse.button === Qt.MiddleButton)
                root.middleClicked()
            else
                root.clicked()
        }
    }
}
