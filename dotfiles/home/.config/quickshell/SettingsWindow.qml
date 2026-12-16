// SettingsWindow.qml — Skyglass system settings.
// Open with: qs ipc call settings open  (Super + Shift + S)

import Quickshell
import Quickshell.Wayland
import QtQuick
import "core"
import "services"
import "components"

PanelWindow {
    id: root

    visible: Settings.settingsOpen
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusiveZone: 0
    mask: Region { item: backdrop }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "skyglass-settings"
    WlrLayershell.keyboardFocus: Settings.settingsOpen
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var sections: [
        { id: "island", label: "Bar & Island", icon: "panel-top" },
        { id: "media", label: "Media", icon: "music-2" },
        { id: "clock", label: "Clock & Date", icon: "calendar-clock" },
        { id: "appearance", label: "Appearance", icon: "palette" },
        { id: "motion", label: "Motion", icon: "activity" },
        { id: "launcher", label: "Launcher", icon: "search" },
        { id: "notifications", label: "Notifications", icon: "bell" },
        { id: "controls", label: "Control Center", icon: "sliders-horizontal" },
        { id: "lock", label: "Lock Screen", icon: "lock" },
        { id: "system", label: "System", icon: "monitor-cog" }
    ]
    property string page: "island"
    property string searchQuery: ""

    IpcHandler {
        target: "settings"
        function open(): void { Settings.openSettings() }
        function close(): void { Settings.closeSettings() }
        function toggle(): void {
            if (Settings.settingsOpen) Settings.closeSettings()
            else Settings.openSettings()
        }
    }

    Rectangle {
        id: backdrop
        anchors.fill: parent
        color: "#B8000715"

        MouseArea {
            anchors.fill: parent
            onClicked: Settings.closeSettings()
        }
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width: Math.min(920, parent.width - 36)
        height: Math.min(650, parent.height - 36)
        radius: 26
        color: Theme.surfaceRaised
        border.width: 1
        border.color: Theme.border
        clip: true

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: mouse => { mouse.accepted = true }
        }

        Row {
            anchors.fill: parent
            spacing: 0

            // Navigation rail
            Rectangle {
                width: 218
                height: parent.height
                color: Theme.surface
                border.color: Theme.separator
                border.width: 0

                Column {
                    anchors.fill: parent
                    anchors.margins: 16
                    spacing: 10

                    Rectangle {
                        width: parent.width
                        height: 42
                        radius: 12
                        color: Theme.surfaceAlt
                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            spacing: 8
                            Icon { anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15; color: Theme.textSecondary }
                            TextInput {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.leftMargin: 35
                                width: parent.width - 46
                                color: Theme.textPrimary
                                selectionColor: Theme.accentFill
                                selectedTextColor: Theme.accentText
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                text: root.searchQuery
                                onTextChanged: root.searchQuery = text
                                Keys.onEscapePressed: { root.searchQuery = ""; focus = false }
                            }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                x: 35
                                text: "Search Settings"
                                color: Theme.textSecondary
                                font.pixelSize: 12
                                visible: root.searchQuery === ""
                            }
                        }
                    }

                    Column {
                        width: parent.width
                        spacing: 4
                        Repeater {
                            model: root.sections.filter(section => section.label.toLowerCase().includes(root.searchQuery.trim().toLowerCase()))
                            delegate: Rectangle {
                                required property var modelData
                                required property int index
                                width: parent.width
                                height: 38
                                radius: 11
                                color: root.page === modelData.id ? Theme.accentFill : "transparent"

                                Row {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    spacing: 10
                                    Icon {
                                        anchors.verticalCenter: parent.verticalCenter
                                        name: modelData.icon
                                        size: 16
                                        color: root.page === modelData.id ? Theme.accentText : Theme.textSecondary
                                    }
                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: modelData.label
                                        font.pixelSize: 12
                                        font.weight: root.page === modelData.id ? Font.DemiBold : Font.Normal
                                        color: root.page === modelData.id ? Theme.accentText : Theme.textPrimary
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.page = modelData.id
                                }
                            }
                        }
                    }


                    Rectangle {
                        width: parent.width
                        height: 54
                        radius: 14
                        color: Theme.surfaceAlt
                        Row {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8
                            Rectangle {
                                width: 30; height: 30; radius: 10
                                anchors.verticalCenter: parent.verticalCenter
                                color: Theme.accentFill
                                Icon { anchors.centerIn: parent; name: "cloud-sun"; size: 17; color: Theme.accentText }
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Label { text: "SKYGLASS"; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.textPrimary }
                                Label { text: "Azure Reverie"; font.pixelSize: 10; color: Theme.textSecondary }
                            }
                        }
                    }
                }
            }

            // Settings content
            Column {
                width: card.width - 218
                height: parent.height
                spacing: 0

                Item {
                    id: header
                    width: parent.width
                    height: 76

                    Column {
                        anchors.left: parent.left
                        anchors.leftMargin: 26
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 4
                        Label {
                            text: {
                                for (let i = 0; i < root.sections.length; ++i)
                                    if (root.sections[i].id === root.page) return root.sections[i].label
                                return "Settings"
                            }
                            font.pixelSize: 20
                            font.weight: Font.DemiBold
                        }
                        Label {
                            text: "Skyglass  /  Azure Reverie"
                            color: Theme.textSecondary
                            font.pixelSize: 11
                        }
                    }

                    Rectangle {
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        width: 32; height: 32; radius: 16
                        color: Theme.surfaceAlt
                        Icon { anchors.centerIn: parent; name: "x"; size: 15; color: Theme.textSecondary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Settings.closeSettings() }
                    }

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 1
                        color: Theme.separator
                    }
                }

                Flickable {
                    id: scroll
                    width: parent.width
                    height: parent.height - header.height
                    contentWidth: width
                    contentHeight: body.implicitHeight + 48
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: body
                        width: scroll.width - 52
                        x: 26
                        y: 22
                        spacing: 24

                        // BAR & ISLAND
                        Column {
                            visible: root.page === "island"
                            width: parent.width
                            spacing: 15

                            Label { text: "Shape and size of the island and the notch."; color: Theme.textSecondary; font.pixelSize: 12 }

                            Row {
                                width: parent.width; height: 58
                                Column {
                                    width: parent.width - 92
                                    spacing: 4
                                    Label { text: "Notch mode"; font.weight: Font.Medium }
                                    Label { text: "Use a compact rounded bar instead of a capsule."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("notchMode", false)
                                    onToggled: Settings.set("notchMode", value)
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Bar height"; font.weight: Font.Medium }
                                    Item { width: 1; height: 1 }
                                    Label { text: Settings.get("islandBarHeight", 34) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "panel-top"
                                    label: "Bar height"
                                    value: (Settings.get("islandBarHeight", 34) - 22) / 18
                                    onMoved: Settings.set("islandBarHeight", Math.round(22 + value * 18))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Collapsed width"; font.weight: Font.Medium }
                                    Item { width: 1; height: 1 }
                                    Label { text: Settings.get("islandCollapsedWidth", 112) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "move-horizontal"
                                    label: "Collapsed width"
                                    value: (Settings.get("islandCollapsedWidth", 112) - 72) / 88
                                    onMoved: Settings.set("islandCollapsedWidth", Math.round(72 + value * 88))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Expanded height"; font.weight: Font.Medium }
                                    Item { width: 1; height: 1 }
                                    Label { text: Settings.get("islandExpandedHeight", 450) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "panel-bottom"
                                    label: "Expanded height"
                                    value: (Settings.get("islandExpandedHeight", 450) - 300) / 180
                                    onMoved: Settings.set("islandExpandedHeight", Math.round(300 + value * 180))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Gap from screen edge"; font.weight: Font.Medium }
                                    Item { width: 1; height: 1 }
                                    Label { text: Settings.get("islandEdgeGap", 8) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "arrow-up-down"
                                    label: "Gap from screen edge"
                                    value: Settings.get("islandEdgeGap", 8) / 32
                                    onMoved: Settings.set("islandEdgeGap", Math.round(value * 32))
                                }
                            }

                            Label { text: "Island dimensions update live as you move these controls."; color: Theme.textTertiary; font.pixelSize: 10; wrapMode: Text.WordWrap }
                        }

                        // MEDIA
                        Column {
                            visible: root.page === "media"
                            width: parent.width
                            spacing: 12
                            Label { text: "Media controls use MPRIS and PipeWire."; color: Theme.textSecondary; font.pixelSize: 12 }
                            Label { text: "Use the media keys to change tracks and volume. The control center exposes the active audio output and volume level."; wrapMode: Text.WordWrap; color: Theme.textPrimary }
                            Label { text: "Keyboard: Super + Alt + ] / [ for next or previous track, Super + Alt + \\ for play or pause."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                        }

                        // CLOCK & DATE
                        Column {
                            visible: root.page === "clock"
                            width: parent.width
                            spacing: 14
                            Label { text: "Choose how time is displayed in the island."; color: Theme.textSecondary; font.pixelSize: 12 }

                            Row {
                                width: parent.width; height: 54
                                Column {
                                    width: parent.width - 92; spacing: 4
                                    Label { text: "24-hour time"; font.weight: Font.Medium }
                                    Label { text: "Use 18:45 instead of 6:45 PM."; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("clock24h", true)
                                    onToggled: Settings.set("clock24h", value)
                                }
                            }
                            Row {
                                width: parent.width; height: 54
                                Column {
                                    width: parent.width - 92; spacing: 4
                                    Label { text: "Show seconds"; font.weight: Font.Medium }
                                    Label { text: "Display seconds in the collapsed island clock."; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("clockShowSeconds", false)
                                    onToggled: Settings.set("clockShowSeconds", value)
                                }
                            }
                        }

                        // APPEARANCE
                        Column {
                            visible: root.page === "appearance"
                            width: parent.width
                            spacing: 14
                            Label { text: "A unified color system for Quickshell, Hyprland, GTK and your apps."; color: Theme.textSecondary; font.pixelSize: 12 }
                            Row {
                                width: parent.width; height: 58
                                Column {
                                    width: parent.width - 92; spacing: 4
                                    Label { text: "Dark appearance"; font.weight: Font.Medium }
                                    Label { text: "Switch between deep night glass and cloud-white surfaces."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Theme.dark
                                    onToggled: Settings.setDark(value)
                                }
                            }
                            Rectangle {
                                width: parent.width; height: 78; radius: 16; color: Theme.surfaceAlt
                                Row {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    Repeater {
                                        model: ["#07142B", "#245AC7", "#8AB4FF", "#D9E7FF", "#FFFFFF"]
                                        delegate: Rectangle { required property string modelData; width: 34; height: 34; radius: 17; color: modelData; border.width: 1; border.color: Theme.border }
                                    }
                                }
                                Column {
                                    anchors.left: parent.left; anchors.leftMargin: 14
                                    anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                                    Label { text: "SKYGLASS — AZURE REVERIE"; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.textSecondary }
                                }
                            }
                            Label { text: "Edit ~/.config/apple-theme/tokens.json and run apple-theme/apply.sh --reload to customize the full desktop palette."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                        }

                        // MOTION
                        Column {
                            visible: root.page === "motion"
                            width: parent.width
                            spacing: 14
                            Label { text: "Set how the island and panels move."; color: Theme.textSecondary; font.pixelSize: 12 }
                            Row {
                                width: parent.width; height: 58
                                Column {
                                    width: parent.width - 92; spacing: 4
                                    Label { text: "Reduce motion"; font.weight: Font.Medium }
                                    Label { text: "Disable spring movement and use reduced transitions."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("reducedMotion", false)
                                    onToggled: {
                                        Settings.set("reducedMotion", value)
                                        Theme.reducedMotion = value
                                    }
                                }
                            }
                        }

                        // LAUNCHER
                        Column {
                            visible: root.page === "launcher"
                            width: parent.width
                            spacing: 14
                            Label { text: "Configure the app search experience."; color: Theme.textSecondary; font.pixelSize: 12 }
                            Row {
                                width: parent.width; height: 58
                                Column {
                                    width: parent.width - 92; spacing: 4
                                    Label { text: "Clear search on open"; font.weight: Font.Medium }
                                    Label { text: "Start with an empty search field each time."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("launcherClearSearch", true)
                                    onToggled: Settings.set("launcherClearSearch", value)
                                }
                            }
                            Label { text: "Open the launcher with Super + R or Super + Space."; color: Theme.textSecondary; font.pixelSize: 11 }
                        }

                        // NOTIFICATIONS
                        Column {
                            visible: root.page === "notifications"
                            width: parent.width
                            spacing: 14
                            Label { text: "Quickshell provides notification popups and a notification history panel."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { text: "Open the Alerts panel from the island or use Super + N to review recent notifications. Popups pause while hovered."; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                        }

                        // CONTROL CENTER
                        Column {
                            visible: root.page === "controls"
                            width: parent.width
                            spacing: 14
                            Label { text: "The control center exposes the live controls supported by this setup."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { text: "Wi-Fi, Bluetooth, display brightness, audio volume, battery state, app shortcuts, wallpaper, screenshots, recording and power actions."; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                            Rectangle {
                                width: 172; height: 40; radius: 12; color: Theme.accentFill
                                Label { anchors.centerIn: parent; text: "Open Control Center"; color: Theme.accentText; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["qs", "ipc", "call", "island", "toggle", "controls"]); Settings.closeSettings() } }
                            }
                        }

                        // LOCK SCREEN
                        Column {
                            visible: root.page === "lock"
                            width: parent.width
                            spacing: 14
                            Label { text: "The Skyglass lock screen uses the shared wallpaper, a large clock and a rounded password field."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { text: "Lock the session with Super + Shift + L."; color: Theme.textPrimary }
                            Rectangle {
                                width: 132; height: 40; radius: 12; color: Theme.accentFill
                                Label { anchors.centerIn: parent; text: "Lock Now"; color: Theme.accentText; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["hyprlock"]) }
                            }
                        }

                        // SYSTEM
                        Column {
                            visible: root.page === "system"
                            width: parent.width
                            spacing: 14
                            Label { text: "Maintain your desktop and regenerate its shared theme."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }

                            Rectangle {
                                width: 176; height: 40; radius: 12; color: Theme.surfaceAlt
                                Label { anchors.centerIn: parent; text: "Restart QuickShell"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sh", "-c", "sleep 0.3; ~/.config/quickshell/tools/restart.sh"]) }
                            }
                            Rectangle {
                                width: 176; height: 40; radius: 12; color: Theme.accentFill
                                Label { anchors.centerIn: parent; text: "Apply Theme"; color: Theme.accentText; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Quickshell.execDetached(["sh", "-c", "~/.config/apple-theme/apply.sh --reload"]) } }
                            }
                            Label { text: "To update from GitHub, run bash scripts/update.sh in your system-setup checkout. Use --full after changing package or app definitions."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                        }
                    }
                }
            }
        }
    }

    Keys.onEscapePressed: Settings.closeSettings()
}
