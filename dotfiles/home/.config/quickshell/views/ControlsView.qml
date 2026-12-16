// ControlsView.qml  -  control center.
//
// Real, working controls:
//   * Volume       -> PipeWire (built into Quickshell)
//   * Brightness   -> the `brightnessctl` command
//   * Wi-Fi        -> the `nmcli` command (NetworkManager)
//   * Bluetooth    -> Quickshell's Bluetooth module
//   * Battery      -> UPower (built into Quickshell)
//
// Missing hardware is handled: no Bluetooth adapter -> the tile is disabled and
// says "Unavailable"; no backlight -> the Display slider is disabled.
//
// Not here yet: Focus, Night Light. Each needs its own backend, we can add them
// one at a time. Notifications are handled by the island itself now
// (services/Notifications.qml + NotificationsWindow.qml).
//
// Programs you need installed: brightnessctl, NetworkManager, bluez,
// pipewire (you almost certainly have the last three).
//
// The row of round shortcut buttons at the bottom opens the other panels
// (apps, files, clipboard, wallpaper, screenshot, record, screens, tray, keys,
// theme, power) and the gear in the top row opens Settings, so nothing needs a
// keyboard shortcut: everything is reachable with the pointer / touchpad.
//
// Keyboard: Tab moves between the tiles and sliders; Enter/Space toggles a
// tile; Left/Right adjusts a slider; Escape closes.

import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import "../core"
import "../components"
import "../services"

Page {
    id: root

    // Asks the island to open another panel: "launcher", "clipboard", ...
    signal openRequested(string name)

    // The files window is a separate overlay, not an island panel.
    signal closeRequested()

    // ---- State ------------------------------------------------------------
    property real brightness: 0.5       // 0..1
    property bool hasBacklight: true    // false once brightnessctl says there is none
    property bool wifiOn: false
    property bool nightLightOn: false
    property bool hasNightLight: false

    readonly property var sink: Pipewire.defaultAudioSink     // your speakers
    readonly property var adapter: Bluetooth.defaultAdapter   // may be null

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery !== null && battery.isPresent
    readonly property bool charging: hasBattery && battery.state === UPowerDeviceState.Charging
    readonly property int batteryPercent: {
        if (!hasBattery) return 0
        // Some versions give 0..1, some 0..100. This handles both.
        return Math.round(battery.percentage <= 1 ? battery.percentage * 100
                                                  : battery.percentage)
    }

    readonly property real volume: (sink && sink.audio) ? Math.min(1, sink.audio.volume) : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false

    // Ask the system for fresh values every time the panel opens.
    onActiveChanged: {
        if (active) {
            readBrightness.running = true
            readWifi.running = true
            checkNightLight.running = true
            readNightLight.running = true
        }
    }

    // PipeWire objects only report changes if we "track" them.
    PwObjectTracker { objects: [ root.sink ] }

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ---- Reading values from commands -------------------------------------
    // Process runs a program. StdioCollector gathers what it prints.
    Process {
        id: readBrightness
        command: ["brightnessctl", "-m"]   // prints: name,class,raw,PERCENT%,max
        stdout: StdioCollector {
            onStreamFinished: {
                const percent = parseInt(this.text.trim().split(",")[3])
                if (!isNaN(percent)) root.brightness = percent / 100
            }
        }
        onExited: (exitCode) => { root.hasBacklight = (exitCode === 0) }
    }

    Process {
        id: readWifi
        command: ["nmcli", "radio", "wifi"]   // prints: enabled / disabled
        stdout: StdioCollector {
            onStreamFinished: root.wifiOn = (this.text.trim() === "enabled")
        }
    }

    Process {
        id: checkNightLight
        command: ["sh", "-c", "command -v wlsunset >/dev/null 2>&1"]
        onExited: (exitCode) => { root.hasNightLight = (exitCode === 0) }
    }

    Process {
        id: readNightLight
        command: ["pgrep", "-x", "wlsunset"]
        onExited: (exitCode) => { root.nightLightOn = (exitCode === 0) }
    }

    // ---- Layout -----------------------------------------------------------
    Column {
        anchors.fill: parent
        anchors.margins: 16
        spacing: 12

        // Top row: time on the left, battery and the Settings gear on the right.
        Item {
            width: parent.width
            height: 24

            Label {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Qt.formatDateTime(clock.date, "HH:mm")
                font.weight: Font.DemiBold
            }

            Row {
                visible: root.hasBattery
                anchors.right: settingsButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 6

                Icon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: root.charging ? "battery-charging" : "battery"
                    size: 18
                    color: Theme.textSecondary
                }

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.batteryPercent + "%" + (root.charging ? " charging" : "")
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsSmall
                    font.letterSpacing: 0.2
                }
            }

            // Settings is a full-screen overlay, so close the island first.
            Rectangle {
                id: settingsButton
                width: 24
                height: 24
                radius: 12
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                color: gearArea.containsMouse ? Theme.border : Theme.surfaceAlt
                Behavior on color { ColorAnimation { duration: Theme.fadeMs } }
                scale: gearArea.pressed ? 0.93 : 1
                Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

                Icon {
                    anchors.centerIn: parent
                    name: "settings"
                    size: 14
                    color: Theme.textSecondary
                }

                MouseArea {
                    id: gearArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.closeRequested()
                        Settings.openSettings()
                    }
                }

                Accessible.role: Accessible.Button
                Accessible.name: "Settings"
            }
        }

        // Two toggle tiles. Tap the tile to switch on/off; tap the > to open
        // the full network / Bluetooth manager.
        Row {
            width: parent.width
            spacing: 10

            Tile {
                width: (parent.width - parent.spacing) / 2
                title: "Wi-Fi"
                subtitle: root.wifiOn ? "On" : "Off"
                icon: root.wifiOn ? "wifi" : "wifi-off"
                on: root.wifiOn
                hasDetails: true
                onClicked: {
                    Quickshell.execDetached(["nmcli", "radio", "wifi", root.wifiOn ? "off" : "on"])
                    root.wifiOn = !root.wifiOn      // update the look immediately
                }
                onDetailsRequested: root.openRequested("wifi")
            }

            Tile {
                width: (parent.width - parent.spacing) / 2
                title: "Focus"
                subtitle: Notifications.dnd ? "On · Do Not Disturb" : "Off"
                icon: Notifications.dnd ? "moon" : "moon"
                on: Notifications.dnd
                onClicked: Notifications.toggleDnd()
            }
        }

        // Focus / do-not-disturb and Night Light, matching the quick tiles.
        Row {
            width: parent.width
            spacing: 10

            Tile {
                width: (parent.width - parent.spacing) / 2
                title: "Bluetooth"
                subtitle: !root.adapter ? "Unavailable"
                                        : root.adapter.enabled ? "On" : "Off"
                icon: "bluetooth"
                enabled: root.adapter !== null
                on: root.adapter ? root.adapter.enabled : false
                hasDetails: root.adapter !== null
                onClicked: {
                    if (root.adapter) root.adapter.enabled = !root.adapter.enabled
                }
                onDetailsRequested: root.openRequested("bluetooth")
            }

            Tile {
                width: (parent.width - parent.spacing) / 2
                title: "Night Light"
                subtitle: !root.hasNightLight ? "Install wlsunset" : (root.nightLightOn ? "On · until 06:00" : "Off")
                icon: "sun"
                enabled: root.hasNightLight
                on: root.nightLightOn
                onClicked: {
                    if (!root.hasNightLight) return
                    if (root.nightLightOn)
                        Quickshell.execDetached(["pkill", "-x", "wlsunset"])
                    else
                        Quickshell.execDetached(["wlsunset", "-T", "6500", "-t", "4000", "-S", "06:00", "-s", "18:00"])
                    root.nightLightOn = !root.nightLightOn
                }
            }
        }

        // Brightness (the sun icon says what it is; no extra label needed)
        SliderBar {
            width: parent.width
            icon: "sun"
            label: "Display brightness"
            enabled: root.hasBacklight
            value: root.brightness
            onMoved: (v) => {
                root.brightness = v
                Quickshell.execDetached(["brightnessctl", "set", Math.round(v * 100) + "%"])
            }
        }

        // Volume
        SliderBar {
            width: parent.width
            icon: (root.muted || root.volume === 0) ? "volume-x" : "volume-2"
            label: "Volume"
            enabled: root.sink !== null && root.sink !== undefined
            value: root.volume
            onMoved: (v) => {
                if (root.sink && root.sink.audio) root.sink.audio.volume = v
            }
        }

        // Shortcuts to everything else the island can do: 2 rows of 6.
        Grid {
            id: shortcuts
            width: parent.width
            columns: 6
            rowSpacing: 8

            readonly property real cell: width / 6

            ShortcutButton {
                width: shortcuts.cell
                icon: "layout-grid"; label: "Apps"
                onClicked: root.openRequested("launcher")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "folder"; label: "Files"
                onClicked: {
                    Files.open()
                    root.closeRequested()
                }
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "clipboard"; label: "Clipboard"
                onClicked: root.openRequested("clipboard")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "image"; label: "Wallpaper"
                onClicked: root.openRequested("wallpapers")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "camera"; label: "Screenshot"
                onClicked: root.openRequested("screenshot")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "video"; label: Recorder.active ? "Recording" : "Record"
                onClicked: root.openRequested("recorder")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "monitor"; label: "Screens"
                onClicked: root.openRequested("screens")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "ellipsis"; label: "Tray"
                onClicked: root.openRequested("tray")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "keyboard"; label: "Keys"
                onClicked: root.openRequested("help")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "sun-moon"; label: Theme.dark ? "Light" : "Dark"
                // Not a panel: flips the theme right here, and remembers it.
                onClicked: Settings.setDark(!Theme.dark)
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "power"; label: "Power"
                onClicked: root.openRequested("power")
            }
            ShortcutButton {
                width: shortcuts.cell
                icon: "bell"; label: "Alerts"
                onClicked: root.openRequested("notifications")
            }
        }
    }
}
