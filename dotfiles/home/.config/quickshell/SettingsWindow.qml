// SettingsWindow.qml — Skyglass system settings.
// Open with: qs ipc call settings open  (Super + Shift + S)

import Quickshell
import Quickshell.Io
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
    // Cover the whole output. Without this the island's 50px bar reservation
    // pushes the scrim down, leaving an undimmed strip across the top.
    exclusionMode: ExclusionMode.Ignore
    mask: Region { item: backdrop }

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "skyglass-settings"
    WlrLayershell.keyboardFocus: Settings.settingsOpen
        ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    readonly property var sections: [
        { id: "island", label: "Bar & Island", icon: "monitor" },
        { id: "media", label: "Media", icon: "music" },
        { id: "clock", label: "Clock & Date", icon: "monitor" },
        { id: "appearance", label: "Appearance", icon: "sun-moon" },
        { id: "motion", label: "Motion", icon: "refresh-cw" },
        { id: "launcher", label: "Launcher", icon: "search" },
        { id: "notifications", label: "Notifications", icon: "bell" },
        { id: "controls", label: "Control Center", icon: "speaker" },
        { id: "lock", label: "Lock Screen", icon: "lock" },
        { id: "system", label: "System", icon: "monitor" }
    ]
    property string page: "island"
    property string searchQuery: ""
    property string paletteQuery: ""
    property string wallpaperSource: ""

    // A search from last time should not hide sections on the next open.
    onVisibleChanged: {
        if (visible) {
            searchQuery = ""
            paletteQuery = ""
            readWallpaper.running = true
        }
    }

    // The overlay sits on the wallpaper, not on whatever black window happens
    // to be focused. Re-read the current wallpaper every time it opens.
    Process {
        id: readWallpaper
        command: ["sh", "-c", "cat \"$HOME/.config/hypr/.wallpaper\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim()
                if (path.length > 0) root.wallpaperSource = encodeURI("file://" + path)
            }
        }
    }

    readonly property var palettes: [
        { id: "skyglass", label: "Skyglass — Azure Reverie", detail: "Cobalt sky · midnight glass", colors: ["#050A18", "#1D2B44", "#7CA8FF", "#8AB4FF", "#70DEC4"] },
        { id: "ariadne", label: "Ariadne", detail: "Soft mauve · twilight plum", colors: ["#17121D", "#392B41", "#D991C1", "#E5A6D0", "#91D9C1"] },
        { id: "catppuccin", label: "Catppuccin", detail: "Pastel blue · mocha", colors: ["#181825", "#313244", "#89B4FA", "#CBA6F7", "#A6E3A1"] },
        { id: "everblush", label: "Everblush", detail: "Muted green · soft rose", colors: ["#111B1D", "#243235", "#83C692", "#8CCF9A", "#E58B8B"] },
        { id: "everforest", label: "Everforest", detail: "Forest green · warm earth", colors: ["#232A2E", "#374247", "#9DB878", "#A7C080", "#DBBC7F"] },
        { id: "gruvbox", label: "Gruvbox", detail: "Retro amber · warm charcoal", colors: ["#1D2021", "#3C3836", "#83A598", "#FABD2F", "#B8BB26"] }
    ]

    readonly property var activePalette: {
        const id = Settings.get("palette", "skyglass")
        for (let i = 0; i < palettes.length; ++i)
            if (palettes[i].id === id) return palettes[i]
        return palettes[0]
    }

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
        // Same scrim as the file manager: dark, but not a black wall.
        color: "#000000"
        opacity: Theme.dark ? 0.55 : 0.28
        focus: Settings.settingsOpen
        Keys.onEscapePressed: Settings.closeSettings()

        MouseArea {
            anchors.fill: parent
            onClicked: Settings.closeSettings()
        }
    }

    // Wallpaper backdrop. Falling back to the scrim above if the file is gone.
    Image {
        id: wallpaper
        anchors.fill: parent
        source: root.wallpaperSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        opacity: status === Image.Ready ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    // Tone the wallpaper down the same amount top to bottom so the card always
    // pops, while keeping the picture visible instead of a black slab.
    Rectangle {
        anchors.fill: parent
        visible: wallpaper.visible
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.dark ? "#99050A18" : "#80FFFFFF" }
            GradientStop { position: 1.0; color: Theme.dark ? "#D9050A18" : "#D9FFFFFF" }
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
                        Item {
                            anchors.fill: parent
                            Icon { x: 12; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 15; color: Theme.textSecondary }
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
                                Icon { anchors.centerIn: parent; name: "sun-moon"; size: 17; color: Theme.accentText }
                            }
                            Column {
                                width: parent.width - 48
                                anchors.verticalCenter: parent.verticalCenter
                                spacing: 2
                                Label {
                                    width: parent.width
                                    text: root.activePalette.label.split(" — ")[0].toUpperCase()
                                    elide: Text.ElideRight
                                    font.pixelSize: 10; font.weight: Font.Bold; color: Theme.textPrimary
                                }
                                Label {
                                    width: parent.width
                                    text: root.activePalette.label.split(" — ")[1] || root.activePalette.detail
                                    elide: Text.ElideRight
                                    font.pixelSize: 10; color: Theme.textSecondary
                                }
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
                            text: root.activePalette.label.replace(" — ", "  /  ")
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
                                    Label { width: parent.width; text: "Show a compact row of status dots instead of the clock pill."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("notchMode", false)
                                    onToggled: (value) => Settings.set("notchMode", value)
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Bar height"; font.weight: Font.Medium }
                                    Item { width: 10; height: 1 }
                                    Label { text: Settings.get("islandBarHeight", 34) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "monitor"
                                    label: "Bar height"
                                    value: (Settings.get("islandBarHeight", 34) - 22) / 18
                                    onMoved: (value) => Settings.set("islandBarHeight", Math.round(22 + value * 18))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Collapsed width"; font.weight: Font.Medium }
                                    Item { width: 10; height: 1 }
                                    Label { text: Settings.get("islandCollapsedWidth", 112) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "arrow-up"
                                    label: "Collapsed width"
                                    value: (Settings.get("islandCollapsedWidth", 112) - 72) / 88
                                    onMoved: (value) => Settings.set("islandCollapsedWidth", Math.round(72 + value * 88))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Expanded height"; font.weight: Font.Medium }
                                    Item { width: 10; height: 1 }
                                    Label { text: Settings.get("islandExpandedHeight", 510) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "monitor"
                                    label: "Expanded height"
                                    value: (Settings.get("islandExpandedHeight", 510) - 300) / 220
                                    onMoved: (value) => Settings.set("islandExpandedHeight", Math.round(300 + value * 220))
                                }
                            }

                            Column {
                                width: parent.width; spacing: 5
                                Row {
                                    width: parent.width
                                    Label { text: "Gap from screen edge"; font.weight: Font.Medium }
                                    Item { width: 10; height: 1 }
                                    Label { text: Settings.get("islandEdgeGap", 8) + " px"; color: Theme.textSecondary; font.pixelSize: 11 }
                                }
                                SliderBar {
                                    width: parent.width
                                    icon: "arrow-up"
                                    label: "Gap from screen edge"
                                    value: Settings.get("islandEdgeGap", 8) / 32
                                    onMoved: (value) => Settings.set("islandEdgeGap", Math.round(value * 32))
                                }
                            }

                            Label { width: parent.width; text: "Island dimensions update live as you move these controls."; color: Theme.textTertiary; font.pixelSize: 10; wrapMode: Text.WordWrap }
                        }

                        // MEDIA
                        Column {
                            visible: root.page === "media"
                            width: parent.width
                            spacing: 12
                            Label { text: "Media controls use MPRIS and PipeWire."; color: Theme.textSecondary; font.pixelSize: 12 }
                            Label { width: parent.width; text: "Use the media keys to change tracks and volume. The control center exposes the active audio output and volume level."; wrapMode: Text.WordWrap; color: Theme.textPrimary }
                            Label { width: parent.width; text: "Keyboard: Super + Alt + ] / [ for next or previous track, Super + Alt + \\ for play or pause."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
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
                                    onToggled: (value) => Settings.set("clock24h", value)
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
                                    onToggled: (value) => Settings.set("clockShowSeconds", value)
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
                                    Label { width: parent.width; text: "Switch between deep night glass and cloud-white surfaces."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Theme.dark
                                    onToggled: (value) => Settings.setDark(value)
                                }
                            }
                            Rectangle {
                                width: parent.width; height: 78; radius: 16; color: Theme.surfaceAlt
                                Row {
                                    anchors.fill: parent; anchors.margins: 14; spacing: 12
                                    Repeater {
                                        model: root.activePalette.colors
                                        delegate: Rectangle { required property string modelData; width: 34; height: 34; radius: 17; color: modelData; border.width: 1; border.color: Theme.border }
                                    }
                                }
                                Column {
                                    anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 14; anchors.rightMargin: 14
                                    anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                                    Label { width: parent.width; text: root.activePalette.label.toUpperCase(); elide: Text.ElideRight; font.pixelSize: 9; font.weight: Font.Bold; color: Theme.textSecondary }
                                }
                            }
                            Label { text: "Color theme"; font.weight: Font.DemiBold; font.pixelSize: 13 }

                            Rectangle {
                                width: parent.width
                                height: 38
                                radius: 11
                                color: Theme.surfaceAlt
                                Icon {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 11
                                    anchors.verticalCenter: parent.verticalCenter
                                    name: "search"
                                    size: 14
                                    color: Theme.textSecondary
                                }
                                TextInput {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 34
                                    anchors.right: parent.right
                                    anchors.rightMargin: 10
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Theme.textPrimary
                                    selectionColor: Theme.accentFill
                                    selectedTextColor: Theme.accentText
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    text: root.paletteQuery
                                    onTextChanged: root.paletteQuery = text
                                }
                                Label {
                                    anchors.left: parent.left
                                    anchors.leftMargin: 34
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Search themes..."
                                    color: Theme.textSecondary
                                    font.pixelSize: 12
                                    visible: root.paletteQuery === ""
                                }
                            }

                            Column {
                                width: parent.width
                                spacing: 6
                                Repeater {
                                    model: root.palettes.filter(p => p.label.toLowerCase().includes(root.paletteQuery.trim().toLowerCase()) || p.id.includes(root.paletteQuery.trim().toLowerCase()))
                                    delegate: Rectangle {
                                        required property var modelData
                                        width: parent.width
                                        height: 58
                                        radius: 12
                                        color: Settings.get("palette", "skyglass") === modelData.id ? Theme.surfaceAlt : Theme.surface
                                        border.width: Settings.get("palette", "skyglass") === modelData.id ? 1 : 0
                                        border.color: Theme.accent

                                        Row {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 11

                                            Rectangle {
                                                width: 9; height: 9; radius: 5
                                                anchors.verticalCenter: parent.verticalCenter
                                                color: modelData.colors[3]
                                            }

                                            Column {
                                                width: Math.max(140, parent.width - 220)
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 3
                                                Label { text: modelData.label; font.pixelSize: 12; font.weight: Font.DemiBold }
                                                Label { text: modelData.detail; color: Theme.textSecondary; font.pixelSize: 10 }
                                            }

                                            Row {
                                                anchors.verticalCenter: parent.verticalCenter
                                                spacing: 4
                                                Repeater {
                                                    model: modelData.colors
                                                    delegate: Rectangle {
                                                        required property string modelData
                                                        width: 14; height: 14; radius: 7
                                                        color: modelData
                                                        border.width: 1
                                                        border.color: Theme.border
                                                    }
                                                }
                                            }

                                            Icon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                visible: Settings.get("palette", "skyglass") === modelData.id
                                                name: "check"
                                                size: 14
                                                color: Theme.accent
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                Settings.set("palette", modelData.id)
                                                Quickshell.execDetached([
                                                    "bash",
                                                    Quickshell.env("HOME") + "/.config/apple-theme/set-preset.sh",
                                                    modelData.id
                                                ])
                                            }
                                        }
                                    }
                                }
                            }

                            Label { width: parent.width; text: "Changing a palette regenerates Hyprland, Quickshell, GTK, foot, Zed, Neovim and btop themes."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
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
                                    Label { width: parent.width; text: "Disable spring movement and use reduced transitions."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("reducedMotion", false)
                                    onToggled: (value) => {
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
                                    Label { width: parent.width; text: "Start with an empty search field each time."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                                }
                                Switch {
                                    anchors.verticalCenter: parent.verticalCenter
                                    checked: Settings.get("launcherClearSearch", true)
                                    onToggled: (value) => Settings.set("launcherClearSearch", value)
                                }
                            }
                            Label { text: "Open the launcher with Super + R or Super + Space."; color: Theme.textSecondary; font.pixelSize: 11 }
                        }

                        // NOTIFICATIONS
                        Column {
                            visible: root.page === "notifications"
                            width: parent.width
                            spacing: 14
                            Label { width: parent.width; text: "Quickshell provides notification popups and a notification history panel."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { width: parent.width; text: "Open the Alerts panel from the island or use Super + N to review recent notifications. Popups pause while hovered."; color: Theme.textPrimary; wrapMode: Text.WordWrap }
                        }

                        // CONTROL CENTER
                        Column {
                            visible: root.page === "controls"
                            width: parent.width
                            spacing: 14
                            Label { width: parent.width; text: "The control center exposes the live controls supported by this setup."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { width: parent.width; text: "Wi-Fi, Bluetooth, display brightness, audio volume, battery state, app shortcuts, wallpaper, screenshots, recording and power actions."; color: Theme.textPrimary; wrapMode: Text.WordWrap }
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
                            Label { width: parent.width; text: "The Skyglass lock screen uses the shared wallpaper, a large clock and a rounded password field."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }
                            Label { text: "Lock the session with Super + Shift + L."; color: Theme.textPrimary }
                            Rectangle {
                                width: 132; height: 40; radius: 12; color: Theme.accentFill
                                Label { anchors.centerIn: parent; text: "Lock Now"; color: Theme.accentText; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { Settings.closeSettings(); Quickshell.execDetached(["hyprlock"]) } }
                            }
                        }

                        // SYSTEM
                        Column {
                            visible: root.page === "system"
                            width: parent.width
                            spacing: 14
                            Label { width: parent.width; text: "Check and apply GitHub updates without repeating the full installer. A terminal shows the update log and any password prompts."; color: Theme.textSecondary; font.pixelSize: 12; wrapMode: Text.WordWrap }

                            Rectangle {
                                width: 196; height: 40; radius: 12; color: Theme.surfaceAlt
                                Label { anchors.centerIn: parent; text: "Check for Updates"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Settings.closeSettings()
                                        Quickshell.execDetached([
                                            "foot", "-e", "bash", "-lc",
                                            "export PATH=\"$HOME/.local/bin:$PATH\"; system-setup-update --check; printf '\\nPress Enter to close...'; read -r"
                                        ])
                                    }
                                }
                            }
                            Rectangle {
                                width: 196; height: 40; radius: 12; color: Theme.accentFill
                                Label { anchors.centerIn: parent; text: "Update Setup"; color: Theme.accentText; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Settings.closeSettings()
                                        Quickshell.execDetached([
                                            "foot", "-e", "bash", "-lc",
                                            "export PATH=\"$HOME/.local/bin:$PATH\"; system-setup-update; printf '\\nPress Enter to close...'; read -r"
                                        ])
                                    }
                                }
                            }

                            Rectangle {
                                width: 220; height: 40; radius: 12; color: Theme.surfaceAlt
                                Label { anchors.centerIn: parent; text: "Full Update · Packages & Apps"; font.weight: Font.DemiBold; font.pixelSize: 12 }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Settings.closeSettings()
                                        Quickshell.execDetached([
                                            "foot", "-e", "bash", "-lc",
                                            "export PATH=\"$HOME/.local/bin:$PATH\"; system-setup-update --full; printf '\\nPress Enter to close...'; read -r"
                                        ])
                                    }
                                }
                            }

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
                            Label { width: parent.width; text: "Use the terminal updater with --full after changing package or app definitions. You can also run bash scripts/update.sh from your setup checkout."; color: Theme.textSecondary; font.pixelSize: 11; wrapMode: Text.WordWrap }
                        }
                    }
                }
            }
        }
    }

}
