// WifiView.qml  -  Wi-Fi manager: see networks, connect, disconnect, forget.
//
//   click a network      opens its row: Connect / Disconnect / Forget
//                        (a new, protected network asks for its password)
//   the switch           turns Wi-Fi on or off
//   the circular arrow   looks for networks again
//   Up / Down  Enter  Escape     from the keyboard
//
// All the real work is done by tools/wifi.sh (NetworkManager's nmcli); this
// file only shows the results and presses the buttons. Your password is sent
// through an environment variable and is never stored by the island.

import Quickshell
import Quickshell.Io
import QtQuick
import "../core"
import "../components"

Page {
    id: root

    signal closeRequested()
    signal openRequested(string name)       // hop to the Bluetooth panel

    readonly property string script:
        Quickshell.env("HOME") + "/.config/quickshell/tools/wifi.sh"

    property string radio: "enabled"        // enabled | disabled | unavailable
    property var networks: []               // { inUse, ssid, signal, security, saved }
    property string expanded: ""            // name of the network whose row is open
    property string password: ""            // what you are typing (kept here, so a
                                            // refresh can't wipe it)
    property bool showPassword: false
    property string status: ""              // one friendly line at the bottom
    property bool busy: false

    readonly property bool scanning: scanProc.running

    function grabFocus() { list.forceActiveFocus() }

    // Fresh data every time the panel opens, and every 8 s while it is open.
    onActiveChanged: {
        if (active) {
            status = ""
            expanded = ""
            password = ""
            stateProc.running = true
            listProc.running = true
            scanProc.running = true        // slower: asks the card to look again
        }
    }
    Timer {
        interval: 8000
        repeat: true
        running: root.active && root.expanded === ""
        onTriggered: { stateProc.running = true; listProc.running = true }
    }

    // ---- Talking to wifi.sh -----------------------------------------------
    function parse(text) {
        const out = []
        const lines = text.split("\n")
        for (let i = 0; i < lines.length; i++) {
            const f = lines[i].split("\t")
            if (f.length < 5 || f[1] === "") continue
            out.push({
                inUse: f[0] === "1",
                ssid: f[1],
                signal: parseInt(f[2]) || 0,
                security: f[3],
                saved: f[4] === "1"
            })
        }
        return out
    }

    Process {
        id: stateProc
        command: ["sh", root.script, "state"]
        stdout: StdioCollector { onStreamFinished: root.radio = this.text.trim() || "unavailable" }
    }
    Process {
        id: listProc
        command: ["sh", root.script, "list"]
        stdout: StdioCollector { onStreamFinished: root.networks = root.parse(this.text) }
    }
    Process {
        id: scanProc
        command: ["sh", root.script, "scan"]
        stdout: StdioCollector { onStreamFinished: root.networks = root.parse(this.text) }
    }

    // One button press = one run of the script. `okText` is shown on success.
    property string okText: ""
    function run(args, secret, workingText, doneText) {
        root.busy = true
        root.status = workingText
        root.okText = doneText
        action.environment = secret ? ({ WIFI_PASSWORD: secret }) : ({})
        action.command = ["sh", root.script].concat(args)
        action.running = true
    }
    Process {
        id: action
        stdout: StdioCollector {
            onStreamFinished: {
                const answer = this.text.trim()
                root.busy = false
                root.password = ""
                if (answer === "ok") {
                    root.status = root.okText
                    root.expanded = ""
                } else {
                    root.status = answer.indexOf("error: ") === 0 ? "Could not do that: " + answer.slice(7)
                                                                  : "Could not do that."
                }
                stateProc.running = true
                listProc.running = true
            }
        }
    }

    function connect(net) {
        root.run(["connect", net.ssid], net.security !== "open" && !net.saved ? root.password : "",
                 "Connecting to " + net.ssid + "...", "Connected to " + net.ssid)
    }
    function disconnect(net) { root.run(["disconnect"], "", "Disconnecting...", "Disconnected from " + net.ssid) }
    function forget(net)     { root.run(["forget", net.ssid], "", "Forgetting " + net.ssid + "...", "Forgot " + net.ssid) }
    function setPower(on)    { root.run(["power", on ? "on" : "off"], "", on ? "Turning Wi-Fi on..." : "Turning Wi-Fi off...", on ? "Wi-Fi is on" : "Wi-Fi is off") }

    // ---- Header: tabs, refresh, switch ----------------------------------------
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
            current: "wifi"
            onPicked: (key) => { if (key !== "wifi") root.openRequested(key) }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 12

            // Look for networks again.
            Rectangle {
                width: 32
                height: 32
                radius: 16
                anchors.verticalCenter: parent.verticalCenter
                visible: root.radio === "enabled"
                color: refreshArea.containsMouse ? Theme.border : Theme.surfaceAlt

                Icon {
                    anchors.centerIn: parent
                    name: "refresh-cw"
                    size: 15
                    color: root.scanning ? Theme.textSecondary : Theme.textPrimary
                }
                MouseArea {
                    id: refreshArea
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !root.scanning
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { listProc.running = true; scanProc.running = true }
                }
                Accessible.role: Accessible.Button
                Accessible.name: "Look for networks again"
            }

            Switch {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.radio !== "unavailable"
                checked: root.radio === "enabled"
                interactive: !root.busy
                accessibleName: "Wi-Fi"
                onToggled: (value) => root.setPower(value)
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
        visible: root.radio !== "enabled" || (root.networks.length === 0 && !root.scanning)

        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            font.weight: Font.Medium
            text: root.radio === "unavailable" ? "Wi-Fi isn't available"
                : root.radio === "disabled" ? "Wi-Fi is off"
                : "No networks found"
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
            visible: root.radio !== "disabled"
            text: root.radio === "unavailable" ? "Install NetworkManager (nmcli)" : "Try the refresh button"
        }
        ActionButton {
            anchors.horizontalCenter: parent.horizontalCenter
            visible: root.radio === "disabled"
            kind: "primary"
            text: "Turn on Wi-Fi"
            onClicked: root.setPower(true)
        }
    }

    // ---- The list ---------------------------------------------------------------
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
        visible: root.radio === "enabled"
        highlightMoveDuration: 0
        boundsBehavior: Flickable.StopAtBounds
        currentIndex: 0

        model: ScriptModel { values: root.networks; objectProp: "ssid" }

        function step(by) {
            currentIndex = Math.max(0, Math.min(count - 1, currentIndex + by))
        }

        Keys.onDownPressed: step(1)
        Keys.onUpPressed: step(-1)
        Keys.onReturnPressed: {
            const net = root.networks[currentIndex]
            if (net) root.expanded = (root.expanded === net.ssid) ? "" : net.ssid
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

            readonly property bool open: root.expanded === modelData.ssid
            readonly property bool secured: modelData.security !== "open"
            readonly property bool needsPassword: secured && !modelData.saved && !modelData.inUse
            readonly property bool selected: ListView.isCurrentItem

            width: list.width
            height: head.height + (open ? body.height + 12 : 0)
            radius: 14
            color: (selected || open) ? Theme.surfaceAlt : "transparent"
            clip: true
            Behavior on height { enabled: !Theme.reducedMotion; NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            onOpenChanged: {
                if (open && needsPassword) Qt.callLater(() => pwField.forceActiveFocus())
                if (!open) list.forceActiveFocus()
            }

            // The always-visible part of the row.
            Item {
                id: head
                width: parent.width
                height: 52

                Rectangle {   // accent bar on the selected row
                    visible: row.selected
                    anchors.left: parent.left
                    anchors.leftMargin: 5
                    anchors.verticalCenter: parent.verticalCenter
                    width: 3; height: 24; radius: 2
                    color: Theme.accent
                }

                SignalBars {
                    id: bars
                    anchors.left: parent.left
                    anchors.leftMargin: 20
                    anchors.verticalCenter: parent.verticalCenter
                    percent: row.modelData.signal
                }

                Column {
                    anchors.left: bars.right
                    anchors.leftMargin: 14
                    anchors.right: marks.left
                    anchors.rightMargin: 8
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Label {
                        width: parent.width
                        text: row.modelData.ssid
                        elide: Text.ElideRight
                        font.weight: Font.DemiBold
                    }
                    Label {
                        width: parent.width
                        elide: Text.ElideRight
                        color: Theme.textSecondary
                        font.pixelSize: Theme.fsSmall
                        text: (row.modelData.inUse ? "Connected"
                             : row.modelData.saved ? "Saved"
                             : row.secured ? row.modelData.security : "Open network")
                              + "  ·  " + row.modelData.signal + "%"
                    }
                }

                Row {
                    id: marks
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8

                    Icon { visible: row.secured; name: "lock"; size: 14; color: Theme.textSecondary
                           anchors.verticalCenter: parent.verticalCenter }
                    Icon { visible: row.modelData.inUse; name: "check"; size: 16; color: Theme.accent
                           anchors.verticalCenter: parent.verticalCenter }
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: list.currentIndex = row.index
                    onClicked: root.expanded = row.open ? "" : row.modelData.ssid
                }
            }

            // The part that opens when you click the row.
            Column {
                id: body
                anchors.top: head.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                spacing: 8

                // Password for a new protected network.
                Row {
                    visible: row.needsPassword
                    width: parent.width
                    spacing: 8

                    Rectangle {
                        width: parent.width - eye.width - join.width - parent.spacing * 2
                        height: 36
                        radius: 12
                        color: Theme.surface
                        border.width: 1
                        border.color: Theme.separator

                        TextInput {
                            id: pwField
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            verticalAlignment: TextInput.AlignVCenter
                            clip: true
                            color: Theme.textPrimary
                            selectionColor: Theme.accentFill
                            selectedTextColor: Theme.accentText
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fsBody
                            echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "•"
                            text: root.password
                            onTextChanged: root.password = text

                            cursorDelegate: Rectangle { width: 2; radius: 1; color: Theme.accent }

                            Keys.onReturnPressed: if (text.length > 0 && !root.busy) root.connect(row.modelData)
                            Keys.onEscapePressed: (event) => { root.expanded = ""; event.accepted = true }

                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: pwField.text === ""
                                text: "Password"
                                color: Theme.textSecondary
                            }
                        }
                    }

                    Rectangle {
                        id: eye
                        width: 36; height: 36; radius: 12
                        color: eyeArea.containsMouse ? Theme.border : Theme.surface
                        Icon { anchors.centerIn: parent; name: root.showPassword ? "eye-off" : "eye"; size: 16
                               color: Theme.textSecondary }
                        MouseArea { id: eyeArea; anchors.fill: parent; hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.showPassword = !root.showPassword }
                        Accessible.role: Accessible.Button
                        Accessible.name: root.showPassword ? "Hide password" : "Show password"
                    }

                    ActionButton {
                        id: join
                        text: "Connect"
                        kind: "primary"
                        enabled: root.password.length > 0 && !root.busy
                        onClicked: root.connect(row.modelData)
                    }
                }

                // Buttons for a network you can act on directly.
                Row {
                    visible: !row.needsPassword
                    spacing: 8

                    ActionButton {
                        visible: !row.modelData.inUse
                        text: "Connect"
                        icon: "wifi"
                        kind: "primary"
                        enabled: !root.busy
                        onClicked: root.connect(row.modelData)
                    }
                    ActionButton {
                        visible: row.modelData.inUse
                        text: "Disconnect"
                        enabled: !root.busy
                        onClicked: root.disconnect(row.modelData)
                    }
                    ActionButton {
                        visible: row.modelData.saved
                        text: "Forget"
                        kind: "danger"
                        enabled: !root.busy
                        onClicked: root.forget(row.modelData)
                    }
                }
            }
        }
    }

    // ---- Footer: one friendly line ---------------------------------------------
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
            text: root.busy ? root.status
                : root.scanning ? "Looking for networks..."
                : root.status !== "" ? root.status
                : root.radio === "enabled" ? root.networks.length + " networks"
                : ""
        }
    }
}
