// Island.qml  -  the dynamic island window.
//
// THE TRICK: one solid, opaque rounded rectangle that changes size. Each
// "mode" has a target size; when the mode changes the rectangle springs to the
// new size and the matching view fades in.
//
//   idle        112x34   clock pill
//   controls    380x388  control center (+ shortcuts to everything else)
//   launcher    520x380  app launcher
//   clipboard   480x380  clipboard history
//   wallpapers  760x210  wallpaper picker
//   wifi        420x400  Wi-Fi manager
//   bluetooth   420x400  Bluetooth manager
//   screenshot  340x226  screenshot (region / screen / window)
//   recorder    340x236  screen recording
//   screens     360x...  which monitor the island lives on
//   help        720x340  keyboard cheat sheet
//   power       400x150  sleep / exit / lock / reboot / off
//   tray        grows    system tray icons
//
// WHEN IT OPENS AND CLOSES is decided by core/IslandState.qml (read its
// header, it's short). This file only draws, and passes it two facts:
// "is the pointer on the island?" and "is a tray menu open?".
//
// From Hyprland keybinds (see hypr/conf/binds/shell.lua):
//   qs ipc call island toggle <panel>     panel = launcher controls clipboard wallpapers
//                                                 wifi bluetooth screenshot recorder screens
//                                                 help power tray
//   qs ipc call island close
//   qs ipc call island recordToggle
//   qs ipc call island moveScreen next|previous|follow|<monitor name>
//   qs ipc call island setTheme light|dark|toggle
//
// DESIGN CHOICE: the Wayland window is always the same (big) size, because
// resizing a real window every animation frame is slow. The window is big and
// see-through (just an invisible host: nothing you can see is translucent) and
// the opaque island moves INSIDE it. `mask` tells Wayland that only the
// island counts for the mouse, so the empty area never blocks apps below.

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Services.SystemTray
import QtQuick
import "core"
import "services"
import "views"

PanelWindow {
    id: root

    // ---- The brain ----------------------------------------------------------
    IslandState {
        id: brain
        hovered: pointer.hovered
        menuOpen: trayView.menuOpen
    }

    readonly property string mode: brain.mode
    readonly property bool expanded: brain.expanded

    // ---- Sizes ----------------------------------------------------------------
    // How many apps currently have a tray icon (the tray panel is sized from it).
    readonly property int trayCount: SystemTray.items.values.length

    readonly property var sizes: ({
        idle:       Qt.size(Settings.get("islandCollapsedWidth", 112), Settings.get("islandBarHeight", 34)),
        controls:   Qt.size(380, Settings.get("islandExpandedHeight", 510)),
        calendar:   Qt.size(320, 360),
        launcher:   Qt.size(520, 380),
        clipboard:  Qt.size(480, 380),
        wallpapers: Qt.size(760, 210),
        wifi:       Qt.size(420, 400),
        bluetooth:  Qt.size(420, 400),
        screenshot: Qt.size(340, 226),
        screens:    Qt.size(360, 122 + 60 * Math.max(1, Quickshell.screens.length)),
        help:       Qt.size(720, 340),
        recorder:   Qt.size(340, 236),
        power:      Qt.size(400, 150),
        notifications: Qt.size(420, 460),
        // Tray: 6 icons per row, 52px each, +24 padding, +22 for the name caption.
        tray:       Qt.size(Math.max(160, Math.min(trayCount, 6) * 52 + 24),
                            Math.max(1, Math.ceil(trayCount / 6)) * 52 + 24 + 22)
    })
    readonly property var target: sizes[mode]

    // When the mode changes, move keyboard focus to the right place. callLater =
    // "a moment later", once the new view is visible (invisible things can't
    // take focus).
    onModeChanged: {
        if (mode === "launcher")        Qt.callLater(() => launcherView.focusSearch())
        else if (mode === "wallpapers") Qt.callLater(() => wallpaperView.grabFocus())
        else if (mode === "clipboard")  Qt.callLater(() => clipboardView.grabFocus())
        else if (mode === "recorder")   Qt.callLater(() => recorderView.forceActiveFocus())
        else if (mode === "power")      Qt.callLater(() => powerView.grabFocus())
        else if (mode === "calendar")   Qt.callLater(() => calendarView.grabFocus())
        else if (mode === "wifi")       Qt.callLater(() => wifiView.grabFocus())
        else if (mode === "bluetooth")  Qt.callLater(() => bluetoothView.grabFocus())
        else if (mode === "screenshot") Qt.callLater(() => screenshotView.forceActiveFocus())
        else                            Qt.callLater(() => island.forceActiveFocus())
    }

    // ---- The window -----------------------------------------------------------
    // Which monitor: see services/Screens.qml (pinned, or "follow me").
    // Touching Settings makes the saved choices (theme, monitor) load at startup.
    screen: Screens.current
    readonly property bool settingsReady: Settings.ready

    // If the island moves to another monitor, close whatever was open.
    Connections {
        target: Screens
        function onCurrentChanged() { brain.close() }
    }

    anchors.top: true                 // top edge only -> centered horizontally
    implicitWidth: 790                // big enough for the largest mode
    implicitHeight: 560               // tallest mode + edge gap, so nothing clips
    color: "transparent"

    // Reserve space like a bar: 8px gap + 34px pill + 8px gap = 50px.
    // Windows start below it; a grown island overlaps them without pushing.
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: Settings.get("islandEdgeGap", 8) * 2 + Settings.get("islandBarHeight", 34)

    // Only the island itself receives mouse input.
    mask: Region { item: island }

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "island"     // hypr/conf/rules.lua matches this name

    // An open panel takes the keyboard (type, Escape). A panel opened by hover
    // alone does NOT: hovering must never stop you typing in another window.
    WlrLayershell.keyboardFocus: (root.expanded && !brain.hoverOpened)
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    // ---- IPC: how Hyprland keybinds talk to us -------------------------------
    IpcHandler {
        target: "island"

        function toggle(mode: string): void { brain.toggle(mode) }
        function close(): void { brain.close() }

        // Start a full-screen recording, or stop the running one.
        function recordToggle(): void { Recorder.toggle() }

        function setTheme(scheme: string): void {
            if (scheme === "toggle") Settings.setDark(!Theme.dark)
            else Settings.setDark(scheme !== "light")
        }

        // Send the island to another monitor.
        //   next / previous   step through the monitors
        //   follow            move with you (call again with a name to stop)
        //   HDMI-A-1 ...      a monitor by name (see `hyprctl monitors`)
        function moveScreen(target: string): void {
            if (target === "next") Screens.next()
            else if (target === "previous") Screens.previous()
            else Screens.choose(target)
        }

        // Turn "follow me" on or off.
        function toggleFollow(): void {
            Screens.choose(Screens.following ? (Screens.current ? Screens.current.name : "") : "follow")
        }
    }

    // ---- The island -----------------------------------------------------------
    Rectangle {
        id: island

        anchors.horizontalCenter: parent.horizontalCenter
        y: Settings.get("islandEdgeGap", 8)

        // Follow the target size; the Behaviors below make every change a spring.
        width: root.target.width
        height: root.target.height

        // A pill when small, big rounded corners when expanded. Computed from
        // the current height, so it morphs smoothly with no extra animation.
        radius: root.expanded ? Math.min(Theme.radiusXl, height / 2)
            : (Settings.get("notchMode", false) ? Theme.radiusMd : height / 2)

        // Solid, opaque surface + a hairline edge (no glass, no blur).
        color: Theme.surfaceRaised
        border.width: 1
        border.color: Theme.separator
        clip: true                    // views can't draw outside the island

        // Press feedback: shrinks slightly the instant you press the pill.
        scale: clockView.pressed ? 0.95 : 1

        // Tells the brain whether the pointer is on the island.
        HoverHandler { id: pointer }

        Behavior on width  { enabled: !Theme.reducedMotion; Spring {} }
        Behavior on height { enabled: !Theme.reducedMotion; Spring {} }
        Behavior on scale  { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

        // Escape closes whatever is open.
        focus: true
        Keys.onEscapePressed: brain.close()

        // ---- The views. Only the one matching `mode` is visible. ------------
        // Each has a FIXED size (not the island's current size), so while the
        // island springs, the content doesn't reflow every frame.

        ClockView {
            id: clockView
            active: root.mode === "idle"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.idle.width
            height: root.sizes.idle.height

            onClicked: brain.toggle("controls")        // left click
            onRightClicked: brain.toggle("launcher")   // right click
            onMiddleClicked: brain.toggle("tray")      // middle click
        }

        CalendarView {
            id: calendarView
            active: root.mode === "calendar"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.calendar.width
            height: root.sizes.calendar.height

            onCloseRequested: brain.close()
        }

        ControlsView {
            id: controlsView
            active: root.mode === "controls"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.controls.width
            height: root.sizes.controls.height

            // The shortcut buttons: open that panel (works with a touchpad).
            onOpenRequested: (name) => brain.toggle(name)

            // Files is a separate window, so the control center just closes.
            onCloseRequested: brain.close()
        }

        WifiView {
            id: wifiView
            active: root.mode === "wifi"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.wifi.width
            height: root.sizes.wifi.height

            onCloseRequested: brain.close()
            onOpenRequested: (name) => brain.toggle(name)
        }

        BluetoothView {
            id: bluetoothView
            active: root.mode === "bluetooth"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.bluetooth.width
            height: root.sizes.bluetooth.height

            onCloseRequested: brain.close()
            onOpenRequested: (name) => brain.toggle(name)
        }

        ScreenshotView {
            id: screenshotView
            active: root.mode === "screenshot"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.screenshot.width
            height: root.sizes.screenshot.height

            onCloseRequested: brain.close()
        }

        ScreensView {
            id: screensView
            active: root.mode === "screens"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.screens.width
            height: root.sizes.screens.height

            onCloseRequested: brain.close()
        }

        HelpView {
            id: helpView
            active: root.mode === "help"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.help.width
            height: root.sizes.help.height

            onCloseRequested: brain.close()
        }

        LauncherView {
            id: launcherView
            active: root.mode === "launcher"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.launcher.width
            height: root.sizes.launcher.height

            onCloseRequested: brain.close()
        }

        ClipboardView {
            id: clipboardView
            active: root.mode === "clipboard"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.clipboard.width
            height: root.sizes.clipboard.height

            onCloseRequested: brain.close()
        }

        WallpaperView {
            id: wallpaperView
            active: root.mode === "wallpapers"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.wallpapers.width
            height: root.sizes.wallpapers.height

            onCloseRequested: brain.close()
        }

        RecorderView {
            id: recorderView
            active: root.mode === "recorder"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.recorder.width
            height: root.sizes.recorder.height

            onCloseRequested: brain.close()
        }

        PowerView {
            id: powerView
            active: root.mode === "power"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.power.width
            height: root.sizes.power.height

            onCloseRequested: brain.close()
        }

        NotificationsView {
            id: notificationsView
            active: root.mode === "notifications"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.notifications.width
            height: root.sizes.notifications.height

            onCloseRequested: brain.close()
        }

        TrayView {
            id: trayView
            active: root.mode === "tray"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            width: root.sizes.tray.width
            height: root.sizes.tray.height

            onCloseRequested: brain.close()
        }
    }
}
