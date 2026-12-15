// IslandState.qml  -  the island's "brain": what is open, and when it opens
// or closes. No drawing happens here, so the rules are easy to read and test.
//
// Island.qml feeds it two facts and listens to one answer:
//   hovered   (in)   the pointer is over the island
//   menuOpen  (in)   a tray menu (its own little window) is showing
//   mode      (out)  "idle", "controls", "launcher", ... which panel is open
//
// THE RULES
//  1. Hover the resting pill for a moment  -> the control center opens.
//     (Not again until the pointer has left the pill once, otherwise a panel
//     that just closed under a resting pointer would instantly re-open.)
//  2. Click / keybind / shortcut button    -> that panel opens ("toggle").
//  3. Moving the pointer OUT of a panel closes it, but only if
//        - the panel has finished resizing, and the pointer was inside it
//          after that ("armed"). Panels have different sizes, so switching
//          from the big control center to the small wallpaper picker moves
//          the island out from under a resting pointer. That is not you
//          leaving, so it must not close.
//        - no tray menu is open. The menu is a separate window, so the
//          pointer "leaves" the island to enter it. When the menu closes
//          and the pointer is outside, the countdown starts.
//  4. A panel opened by keybind while the pointer is elsewhere just stays
//     until you use it, press Escape, or enter and leave it.

import QtQuick

QtObject {
    id: root

    // ---- Inputs (set by Island.qml) ---------------------------------------
    property bool hovered: false
    property bool menuOpen: false

    // ---- Tunables (milliseconds) ------------------------------------------
    property int openDelay: 90       // pointer on the pill this long -> open
    property int closeDelay: 300     // pointer gone this long -> close
    property int settleDelay: 650    // time the island needs to finish resizing

    // ---- State -------------------------------------------------------------
    property string mode: "idle"
    readonly property bool expanded: mode !== "idle"

    // Opened by the pointer alone. Such a panel must not grab the keyboard,
    // so hovering never stops you typing in another window.
    property bool hoverOpened: false

    // The pointer has been inside the settled panel, so leaving it counts.
    property bool armed: false

    // After closing, hover may not open the island again until the pointer
    // has left the pill at least once.
    property bool openLocked: false

    // ---- Actions ------------------------------------------------------------
    // Open `name`, or close it if it is already open.
    function toggle(name) {
        hoverOpened = false
        mode = (mode === name) ? "idle" : name
    }

    function close() { mode = "idle" }

    // ---- Reacting to changes -----------------------------------------------
    onModeChanged: {
        armed = false
        closeTimer.stop()
        openTimer.stop()

        if (mode === "idle") {
            settleTimer.stop()
            hoverOpened = false
            openLocked = hovered           // pointer still resting on the pill?
        } else {
            settleTimer.restart()          // wait for the resize, then look
        }
    }

    onHoveredChanged: {
        if (hovered) {
            closeTimer.stop()
            if (mode === "idle") {
                if (!openLocked) openTimer.restart()
            } else if (!settleTimer.running) {
                armed = true               // entered the settled panel
            }
        } else {
            openTimer.stop()
            if (mode === "idle") openLocked = false
            else if (armed && !menuOpen) closeTimer.restart()
        }
    }

    onMenuOpenChanged: {
        if (menuOpen) {
            closeTimer.stop()
        } else if (expanded && armed && !hovered) {
            closeTimer.restart()           // menu finished and you're not here
        }
    }

    // ---- Timers ---------------------------------------------------------------
    property Timer openTimer: Timer {
        interval: root.openDelay
        onTriggered: {
            if (root.hovered && root.mode === "idle" && !root.openLocked) {
                root.hoverOpened = true
                root.mode = "controls"
                // The pointer is on it right now, and it only grows around the
                // pointer, so a quick flick away must still close it.
                root.armed = true
            }
        }
    }

    property Timer closeTimer: Timer {
        interval: root.closeDelay
        onTriggered: {
            if (!root.hovered && !root.menuOpen && root.mode !== "idle")
                root.mode = "idle"
        }
    }

    // The island has stopped moving: from now on the pointer position counts.
    property Timer settleTimer: Timer {
        interval: root.settleDelay
        onTriggered: root.armed = root.hovered
    }
}
