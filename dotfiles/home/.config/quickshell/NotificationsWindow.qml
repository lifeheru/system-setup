// NotificationsWindow.qml  -  where notification popups appear.
//
// A small, separate layer-shell window in the top-right corner (above normal
// windows) so popups do not disturb the island's own size or animations. It is
// pointer-transparent except where a card actually is (`mask`), and it never
// takes keyboard focus.
//
// Logic lives in services/Notifications.qml; a card is components/NotificationCard.qml.

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import "core"
import "components"
import "services"

PanelWindow {
    id: root

    screen: Screens.current

    anchors { top: true; right: true }
    margins { top: 56; right: 14 }

    implicitWidth: 380
    implicitHeight: Math.max(1, pile.implicitHeight)
    color: "transparent"

    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "qs-notifications"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    // Only the cards catch the mouse; the rest lets clicks through.
    mask: Region { item: pile }

    Column {
        id: pile
        anchors.top: parent.top
        anchors.right: parent.right
        spacing: 10

        Repeater {
            model: Notifications.active
            delegate: NotificationCard { notification: modelData }
        }
    }

    // Terminal / keybind control of the daemon.
    IpcHandler {
        target: "notifications"

        function dnd(): void { Notifications.toggleDnd() }
        function dismissAll(): void { Notifications.dismissAll() }
        function clear(): void { Notifications.clearHistory() }
    }
}
