// TrayView.qml  -  the system tray: icons of background apps
// (Discord, Steam, nm-applet, a password manager, ...).
//
// How it works: apps announce themselves over D-Bus using a standard called
// StatusNotifierItem. Quickshell collects them for us in SystemTray.items, and
// we draw one icon per item. We are only the display: the app decides what
// its menu contains. (These icons are the apps' own, not Lucide.)
//
// Mouse:
//   left click   -> the app's main action (usually "open its window"), then close
//   right click  -> the app's menu   (touchpad: two-finger click, or press and hold)
//   middle click -> the app's secondary action
//   hover        -> the app's name appears along the bottom (our tooltip)
//
// Only apps that are currently running AND support a tray icon appear here.
// If something is missing, it isn't offering a tray icon to Wayland shells.

import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import "../core"

Page {
    id: root

    signal closeRequested()

    // Name of the icon under the pointer ("" = none).
    property string hoverTitle: ""

    // How many app menus are showing right now. An app's menu is its own little
    // window, so while one is open the pointer is no longer "on the island".
    // Island.qml reads this so it doesn't close (and kill the menu) meanwhile.
    property int openMenus: 0
    readonly property bool menuOpen: openMenus > 0

    // Shown when nothing is in the tray.
    Label {
        anchors.centerIn: parent
        visible: SystemTray.items.values.length === 0
        text: "No tray apps"
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
        font.letterSpacing: 0.2
    }

    // Flow lays icons out left to right and wraps to a new row when full.
    Flow {
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: 12
        spacing: 4

        // One slot per tray item.
        Repeater {
            model: SystemTray.items

            delegate: Rectangle {
                id: slot
                required property var modelData     // the SystemTrayItem

                readonly property string name:
                    modelData.tooltipTitle || modelData.title || modelData.id || ""

                width: 48
                height: 48
                radius: Theme.radiusMd
                color: area.containsMouse ? Theme.surfaceAlt : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

                // Press feedback on pointer-down.
                scale: area.pressed ? 0.92 : 1
                Behavior on scale { enabled: !Theme.reducedMotion; Spring { epsilon: 0.002 } }

                // The app's own menu, anchored just under this icon. Using a
                // QsMenuAnchor (not a fire-and-forget call) lets us KNOW when
                // the menu is open, see `menuOpen` above.
                QsMenuAnchor {
                    id: menuAnchor
                    menu: slot.modelData.menu
                    anchor.edges: Edges.Bottom | Edges.Left
                    anchor.gravity: Edges.Bottom | Edges.Right

                    onOpened: root.openMenus += 1
                    onClosed: root.openMenus = Math.max(0, root.openMenus - 1)
                }

                function showMenu() {
                    if (!slot.modelData.hasMenu) return
                    // The menu needs our position measured from the top-left of
                    // the shell window.
                    const p = slot.mapToItem(null, 0, 0)
                    menuAnchor.anchor.window = QsWindow.window
                    menuAnchor.anchor.rect = Qt.rect(p.x, p.y, slot.width, slot.height)
                    menuAnchor.open()
                }

                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: 26
                    height: 26
                    source: slot.modelData.icon
                    sourceSize: Qt.size(52, 52)
                    fillMode: Image.PreserveAspectFit
                    visible: status === Image.Ready
                }

                // If the icon can't load, show the app's first letter instead.
                Label {
                    anchors.centerIn: parent
                    visible: icon.status !== Image.Ready
                    text: (slot.name || "?").charAt(0).toUpperCase()
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fsTitle + 1
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton

                    onContainsMouseChanged: {
                        if (containsMouse) root.hoverTitle = slot.name
                        else if (root.hoverTitle === slot.name) root.hoverTitle = ""
                    }

                    // Touchpad-friendly: press and hold shows the app's menu, for
                    // when a two-finger click is awkward.
                    onPressAndHold: {
                        if (slot.modelData.hasMenu) slot.showMenu()
                    }

                    onClicked: (mouse) => {
                        const item = slot.modelData

                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate()
                            return
                        }

                        // Some apps ONLY have a menu ("onlyMenu"): left click shows it too.
                        if (mouse.button === Qt.RightButton || item.onlyMenu) {
                            if (item.hasMenu) slot.showMenu()
                            return
                        }

                        item.activate()
                        root.closeRequested()
                    }
                }

                Accessible.role: Accessible.Button
                Accessible.name: slot.name
            }
        }
    }

    // Our tooltip: the hovered app's name.
    Label {
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 8
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width - 24
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.hoverTitle
        color: Theme.textSecondary
        font.pixelSize: Theme.fsSmall
        visible: SystemTray.items.values.length > 0
    }
}
