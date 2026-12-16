// BluetoothView.qml  -  Bluetooth manager: scan, pair, connect, disconnect, forget.
//
//   click a device    opens its row: Connect / Disconnect / Pair / Forget
//   the switch        Bluetooth on / off
//   the circular arrow   scan for new devices again (it also scans by itself
//                        for ~15 seconds when the panel opens)
//   Up / Down  Enter  Escape     from the keyboard
//
// Uses Quickshell's built-in Bluetooth support (it talks to BlueZ), so new
// devices appear live as they are found.
//
// Note: a few devices ask you to confirm a PIN while pairing. The island can't
// show that question; for those, use Blueman (blueman-manager) once, and after
// that they reconnect from here.

import Quickshell
import Quickshell.Bluetooth
import QtQuick
import "../core"
import "../components"

Page {
    id: root

    signal closeRequested()
    signal openRequested(string name)       // hop to the Wi-Fi panel

    readonly property var adapter: Bluetooth.defaultAdapter
    property string expanded: ""            // address of the device whose row is open

    // The devices, sorted: connected first, then paired, then by name.
    readonly property var devices: {
        if (!adapter) return []
        const list = adapter.devices.values.slice()
        list.sort((a, b) => {
            if (a.connected !== b.connected) return a.connected ? -1 : 1
            const pa = (a.paired === true || a.bonded === true)
            const pb = (b.paired === true || b.bonded === true)
            if (pa !== pb) return pa ? -1 : 1
            return label(a).localeCompare(label(b))
        })
        return list
    }

    function label(dev) { return dev.name && dev.name !== "" ? dev.name : dev.address }

    function isPaired(dev) { return dev.paired === true || dev.bonded === true }

    // Which picture for which kind of device (BlueZ names its kinds).
    function iconFor(dev) {
        const kind = (dev.icon || "").toLowerCase()
        if (kind.indexOf("head") >= 0)                              return "headphones"
        if (kind.indexOf("keyboard") >= 0)                          return "keyboard"
        if (kind.indexOf("mouse") >= 0 || kind.indexOf("pointing") >= 0) return "mouse"
        if (kind.indexOf("phone") >= 0)                             return "smartphone"
        if (kind.indexOf("speaker") >= 0 || kind.indexOf("audio") >= 0) return "speaker"
        if (kind.indexOf("computer") >= 0 || kind.indexOf("laptop") >= 0) return "laptop"
        return "bluetooth"
    }

    function statusOf(dev) {
        if (dev.connected) {
            const battery = dev.batteryAvailable ? "  ·  battery " + Math.round(dev.battery * 100) + "%" : ""
            return "Connected" + battery
        }
        if (dev.pairing) return "Pairing..."
        return isPaired(dev) ? "Paired" : "Available"
    }

    function grabFocus() { list.forceActiveFocus() }

    // ---- Scanning ---------------------------------------------------------------
    // Scanning drains the battery, so it runs for 15 seconds, then stops.
    function scan() {
        if (adapter && adapter.enabled) {
            adapter.discovering = true
            stopScan.restart()
        }
    }
    Timer {
        id: stopScan
        interval: 15000
        onTriggered: { if (root.adapter) root.adapter.discovering = false }
    }

    onActiveChanged: {
        if (active) {
            expanded = ""
            scan()
        } else {
            stopScan.stop()
            if (adapter) adapter.discovering = false
        }
    }

    // ---- Header --------------------------------------------------------------------
    Item {
        id: header
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 64

        Segmented {
            anchors.left: parent.left
            anchors.leftMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 200
            options: [
                { key: "wifi",      label: "Wi-Fi",     icon: "wifi" },
                { key: "bluetooth", label: "Bluetooth", icon: "bluetooth" }
            ]
            current: "bluetooth"
            onPicked: (key) => { if (key !== "bluetooth") root.openRequested(key) }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            Rectangle {
                width: 32
                height: 32
                radius: 16
                anchors.verticalCenter: parent.verticalCenter
                visible: root.adapter && root.adapter.enabled
                color: refreshArea.containsMouse ? Theme.border : Theme.surfaceAlt

                Icon {
                    anchors.centerIn: parent
                    name: "refresh-cw"
                    size: 15
                    color: (root.adapter && root.adapter.discovering) ? Theme.textSecondary : Theme.textPrimary
                }
                MouseArea {
                    id: refreshArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: root.adapter && !root.adapter.discovering
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.scan()
                }
                Accessible.role: Accessible.Button
                Accessible.name: "Scan for devices"
            }

            Switch {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.adapter !== null
                checked: root.adapter ? root.adapter.enabled : false
                accessibleName: "Bluetooth"
                onToggled: (value) => {
                    if (!root.adapter) return
                    root.adapter.enabled = value
                    if (value) root.scan()
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            height: 1
            color: Theme.separator
        }
    }

    // ---- Messages when there is no list ---------------------------------------
    Column {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 6
        spacing: 10
        visible: !root.adapter || !root.adapter.enabled || list.count === 0

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            font.weight: Font.Medium
            text: !root.adapter ? "No Bluetooth adapter found"
                : !root.adapter.enabled ? "Bluetooth is off"
                : root.adapter.discovering ? "Looking for devices..."
                : "No devices found"
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.adapter && root.adapter.enabled
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
            text: "Put your device in pairing mode"
        }
        ActionButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.adapter && !root.adapter.enabled
            kind: "primary"
            text: "Turn on Bluetooth"
            onClicked: { root.adapter.enabled = true; root.scan() }
        }
    }

    // ---- The device list ---------------------------------------------------------
    ListView {
        id: list
        anchors.top: header.bottom
        anchors.topMargin: 8
        anchors.bottom: footer.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        clip: true
        spacing: 2
        visible: root.adapter && root.adapter.enabled
        highlightMoveDuration: 0
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0

        model: ScriptModel { values: root.devices; objectProp: "address" }

        function step(by) { currentIndex = Math.max(0, Math.min(count - 1, currentIndex + by)) }

        Keys.onDownPressed: step(1)
        Keys.onUpPressed: step(-1)
        Keys.onReturnPressed: {
            const dev = root.devices[currentIndex]
            if (dev) root.expanded = (root.expanded === dev.address) ? "" : dev.address
        }
        Keys.onEscapePressed: (event) => {
            if (root.expanded !== "") root.expanded = ""
            else root.closeRequested()
            event.accepted = true
        }
        // No arrow keys (60% keyboards)? Ctrl + J / K, or Ctrl + N / P, also move.
        Keys.onPressed: (event) => {
            if (!(event.modifiers & Qt.ControlModifier)) return
            if (event.key === Qt.Key_J || event.key === Qt.Key_N) { step(1); event.accepted = true }
            else if (event.key === Qt.Key_K || event.key === Qt.Key_P) { step(-1); event.accepted = true }
        }

        delegate: Rectangle {
            id: row
            required property var modelData
            required property int index

            readonly property bool open: root.expanded === modelData.address
            readonly property bool selected: ListView.isCurrentItem
            readonly property bool paired: root.isPaired(modelData)

            width: list.width
            height: head.height + (open ? body.height + 12 : 0)
            radius: 14
            color: (selected || open) ? Theme.surfaceAlt : "transparent"
            clip: true
            Behavior on height { enabled: !Theme.reducedMotion; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            // After "Pair", wait for BlueZ to finish, then trust the device (so it
            // reconnects by itself later) and connect. Checked a few times a second
            // for up to 20 s.
            property int tries: 0
            Timer {
                id: pairWatch
                interval: 800
                repeat: true
                onTriggered: {
                    row.tries++
                    if (row.paired) {
                        stop()
                        row.modelData.trusted = true
                        row.modelData.connect()
                    } else if (row.tries > 25 || !row.modelData.pairing && row.tries > 3) {
                        stop()
                    }
                }
            }

            Item {
                id: head
                width: parent.width
                height: 52

                Rectangle {
                    visible: row.selected
                    anchors.left: parent.left
                    anchors.leftMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; height: 24; radius: 2
                    color: Theme.accent
                }

                Rectangle {
                    id: tile
                    anchors.left: parent.left
                    anchors.leftMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34; height: 34; radius: 10
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.separator
                    Icon { anchors.centerIn: parent; name: root.iconFor(row.modelData); size: 17
                           color: row.modelData.connected ? Theme.accent : Theme.textSecondary }
                }

                Column {
                    anchors.left: tile.right
                    anchors.leftMargin: 12
                    anchors.right: marks.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Label {
                        width: parent.width
                        text: root.label(row.modelData)
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                    }
                    Label {
                        width: parent.width
                        text: root.statusOf(row.modelData)
                        elide: Text.ElideRight
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsSmall
                    }
                }

                Row {
                    id: marks
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    Icon { visible: row.modelData.connected; name: "check"; size: 16; color: Theme.accent }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = row.index
                    onClicked: root.expanded = row.open ? "" : row.modelData.address
                }
            }

            Row {
                id: body
                anchors.top: head.bottom
                anchors.left: parent.left
                anchors.leftMargin: 16
                spacing: 8

                ActionButton {
                    visible: row.modelData.connected
                    text: "Disconnect"
                    onClicked: row.modelData.disconnect()
                }
                ActionButton {
                    visible: !row.modelData.connected && row.paired
                    text: "Connect"
                    icon: "bluetooth"
                    kind: "primary"
                    onClicked: row.modelData.connect()
                }
                ActionButton {
                    visible: !row.paired && !row.modelData.connected
                    text: row.modelData.pairing ? "Pairing..." : "Pair and connect"
                    icon: "bluetooth"
                    kind: "primary"
                    enabled: !row.modelData.pairing
                    onClicked: { row.tries = 0; row.modelData.pair(); pairWatch.restart() }
                }
                ActionButton {
                    visible: row.paired
                    text: "Forget"
                    kind: "danger"
                    onClicked: { row.modelData.forget(); root.expanded = "" }
                }
            }
        }
    }

    // ---- Footer -----------------------------------------------------------------------
    Item {
        id: footer
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 34

        Label {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            elide: Text.ElideRight
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
            text: !root.adapter ? ""
                : root.adapter.discovering ? "Scanning for devices..."
                : "Asked for a PIN? Pair it once in Blueman, then use it here"
        }
    }
}
