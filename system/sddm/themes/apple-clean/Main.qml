import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Rectangle {
    id: root
    anchors.fill: parent
    color: "#0b0b0f"

    // ---- state ----------------------------------------------------------
    property var userNames: ({})
    property var userRealNames: ({})
    property var sessionNames: ({})
    property int userIndex: Math.max(0, Math.min(userModel.lastIndex === undefined ? 0 : userModel.lastIndex, Math.max(0, userModel.count - 1)))
    property int sessionIndex: 0
    property bool sessionChosen: false
    property bool busy: false

    function currentUserName() {
        if (userNames[userIndex] !== undefined)
            return userNames[userIndex];
        if (userModel.lastUser && userModel.lastUser.length > 0)
            return userModel.lastUser;
        return "";
    }

    function currentRealName() {
        return userRealNames[userIndex] !== undefined ? userRealNames[userIndex] : "";
    }

    function displayName() {
        var real = currentRealName();
        if (real && real.length > 0)
            return real;
        var name = currentUserName();
        return name.length > 0 ? name : qsTr("Welcome");
    }

    function initialOf(name) {
        if (!name || name.length === 0)
            return "?";
        var trimmed = String(name).trim();
        return trimmed.length > 0 ? trimmed.charAt(0).toUpperCase() : "?";
    }

    function registerUser(i, name, realName) {
        var names = Object.assign({}, root.userNames);
        names[i] = name;
        root.userNames = names;
        var reals = Object.assign({}, root.userRealNames);
        reals[i] = realName || "";
        root.userRealNames = reals;
    }

    function registerSession(i, name) {
        var names = Object.assign({}, root.sessionNames);
        names[i] = name;
        root.sessionNames = names;
        if (!root.sessionChosen && name === "Hyprland") {
            root.sessionChosen = true;
            root.sessionIndex = i;
        }
    }

    function currentSessionName() {
        return sessionNames[sessionIndex] !== undefined ? sessionNames[sessionIndex] : "Hyprland";
    }

    function cycleUser() {
        if (userModel.count > 1) {
            userIndex = (userIndex + 1) % userModel.count;
            passwordField.text = "";
            errorText.text = "";
            passwordField.forceActiveFocus();
        }
    }

    function cycleSession() {
        if (sessionModel.count > 1) {
            var next = (sessionIndex + 1) % sessionModel.count;
            sessionIndex = next;
            sessionChosen = true;
        }
    }

    function capsLockOn() {
        return typeof keyboard !== "undefined" && keyboard !== null && keyboard.capsLock === true;
    }

    function canSuspend() { return typeof sddm !== "undefined" && sddm.canSuspend; }
    function canReboot() { return typeof sddm !== "undefined" && sddm.canReboot; }
    function canPowerOff() { return typeof sddm !== "undefined" && sddm.canPowerOff; }

    function runPower(action) {
        if (typeof sddm === "undefined")
            return;
        if (action === "suspend")
            sddm.suspend();
        else if (action === "reboot")
            sddm.reboot();
        else if (action === "powerOff")
            sddm.powerOff();
    }

    function submit() {
        if (busy)
            return;
        var user = currentUserName();
        if (user.length === 0) {
            errorText.text = qsTr("No user selected");
            return;
        }
        if (passwordField.text.length === 0) {
            errorText.text = qsTr("Enter your password");
            passwordField.forceActiveFocus();
            return;
        }
        errorText.text = "";
        busy = true;
        sddm.login(user, passwordField.text, sessionIndex);
    }

    // Hidden models: collect display names without relying on internal roles.
    Repeater {
        model: userModel
        delegate: Item {
            visible: false
            Component.onCompleted: root.registerUser(index, model.name, model.realName || "")
        }
    }

    Repeater {
        model: sessionModel
        delegate: Item {
            visible: false
            Component.onCompleted: root.registerSession(index, model.name || "")
        }
    }

    Connections {
        target: sddm
        function onLoginSucceeded() {
            root.busy = false;
            passwordField.text = "";
        }
        function onLoginFailed() {
            root.busy = false;
            errorText.text = qsTr("Incorrect password");
            passwordField.text = "";
            passwordField.forceActiveFocus();
        }
        function onInformationMessage(message) {
            root.busy = false;
            errorText.text = message;
        }
    }

    Component.onCompleted: {
        passwordField.forceActiveFocus();
    }

    // ---- background -----------------------------------------------------
    Image {
        id: background
        anchors.fill: parent
        source: Qt.resolvedUrl("background.jpg")
        fillMode: Image.PreserveAspectCrop
        smooth: true
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#990b0b0f" }
            GradientStop { position: 0.5; color: "#7a0b0b0f" }
            GradientStop { position: 1.0; color: "#e60b0b0f" }
        }
    }

    // ---- clock ----------------------------------------------------------
    Column {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 48
        anchors.topMargin: 40
        spacing: 0

        Text {
            id: clockText
            color: "#f5f5f7"
            font.family: "Inter"
            font.pixelSize: 46
            font.weight: Font.DemiBold
            font.letterSpacing: -1.0
        }

        Text {
            id: dateText
            color: "#b9b9c4"
            font.family: "Inter"
            font.pixelSize: 15
            font.weight: Font.Medium
        }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            var now = new Date();
            clockText.text = now.toLocaleTimeString(Qt.locale(), "hh:mm");
            dateText.text = now.toLocaleDateString(Qt.locale(), "dddd d MMMM");
        }
    }

    // ---- login card -----------------------------------------------------
    Rectangle {
        id: card
        width: 400
        height: cardColumn.implicitHeight + 64
        anchors.centerIn: parent
        radius: 28
        color: "#d414141b"
        border.width: 1
        border.color: "#2bffffff"

        ColumnLayout {
            id: cardColumn
            anchors.fill: parent
            anchors.margins: 32
            spacing: 0

            Item {
                Layout.alignment: Qt.AlignHCenter
                width: 96
                height: 96

                Rectangle {
                    id: avatar
                    anchors.fill: parent
                    radius: width / 2
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: "#3a3a46" }
                        GradientStop { position: 1.0; color: "#1d1d25" }
                    }
                    border.width: 1
                    border.color: "#3dffffff"

                    Text {
                        anchors.centerIn: parent
                        text: root.initialOf(root.displayName())
                        color: "#ffffff"
                        font.family: "Inter"
                        font.pixelSize: 38
                        font.weight: Font.DemiBold
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    cursorShape: userModel.count > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.cycleUser()
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 18
                text: root.displayName()
                color: "#ffffff"
                font.family: "Inter"
                font.pixelSize: 26
                font.weight: Font.DemiBold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                text: userModel.count > 1 ? qsTr("Click the avatar to switch user") : qsTr("Enter your password")
                color: "#9f9fab"
                font.family: "Inter"
                font.pixelSize: 13
            }

            TextField {
                id: passwordField
                Layout.fillWidth: true
                Layout.topMargin: 26
                Layout.preferredHeight: 52
                placeholderText: qsTr("Password")
                placeholderTextColor: "#777783"
                color: "#ffffff"
                font.family: "Inter"
                font.pixelSize: 16
                echoMode: TextInput.Password
                passwordCharacter: "\u2022"
                selectByMouse: true
                focus: true
                inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                leftPadding: 18
                rightPadding: 18
                topPadding: 0
                bottomPadding: 0
                verticalAlignment: TextInput.AlignVCenter

                background: Rectangle {
                    radius: 14
                    color: passwordField.activeFocus ? "#282833" : "#1c1c24"
                    border.width: 1
                    border.color: errorText.text.length > 0
                                  ? "#ff5f64"
                                  : (passwordField.activeFocus ? "#8b8b99" : "#2e2e3a")
                    Behavior on color { ColorAnimation { duration: 120 } }
                    Behavior on border.color { ColorAnimation { duration: 120 } }
                }

                onAccepted: root.submit()
                onTextEdited: if (errorText.text.length > 0) errorText.text = ""
                Keys.onEscapePressed: {
                    passwordField.text = "";
                    errorText.text = "";
                }
            }

            Text {
                id: errorText
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 10
                text: ""
                visible: text.length > 0
                color: "#ff7a7f"
                font.family: "Inter"
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 8
                text: qsTr("Caps Lock is on")
                visible: root.capsLockOn()
                color: "#f6c453"
                font.family: "Inter"
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Button {
                id: loginButton
                Layout.fillWidth: true
                Layout.topMargin: 18
                Layout.preferredHeight: 48
                enabled: !root.busy
                text: root.busy ? qsTr("Signing in...") : qsTr("Sign in")
                hoverEnabled: true

                background: Rectangle {
                    radius: 14
                    color: !loginButton.enabled
                           ? "#7a7a86"
                           : (loginButton.pressed ? "#d0d0d8" : (loginButton.hovered ? "#ffffff" : "#f1f1f5"))
                    Behavior on color { ColorAnimation { duration: 100 } }
                }

                contentItem: Text {
                    text: loginButton.text
                    color: "#111117"
                    font.family: "Inter"
                    font.pixelSize: 15
                    font.weight: Font.DemiBold
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                }

                onClicked: root.submit()
            }

            Item {
                Layout.fillWidth: true
                Layout.topMargin: 18
                Layout.preferredHeight: 22

                Text {
                    anchors.centerIn: parent
                    text: qsTr("Session") + " \u00b7 " + root.currentSessionName()
                    color: "#8e8e9c"
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    font.letterSpacing: 0.3
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton
                    enabled: sessionModel.count > 1
                    cursorShape: sessionModel.count > 1 ? Qt.PointingHandCursor : Qt.ArrowCursor
                    onClicked: root.cycleSession()
                }
            }
        }
    }

    // ---- power controls -------------------------------------------------
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 36
        anchors.bottomMargin: 32
        spacing: 10

        Repeater {
            model: [
                { label: qsTr("Sleep"), action: "suspend", shown: root.canSuspend() },
                { label: qsTr("Restart"), action: "reboot", shown: root.canReboot() },
                { label: qsTr("Shut down"), action: "powerOff", shown: root.canPowerOff() }
            ]

            delegate: Rectangle {
                visible: modelData.shown
                width: powerLabel.implicitWidth + 32
                height: 36
                radius: 18
                color: powerArea.containsMouse ? "#26ffffff" : "#6614141b"
                border.width: 1
                border.color: "#26ffffff"

                Behavior on color { ColorAnimation { duration: 100 } }

                Text {
                    id: powerLabel
                    anchors.centerIn: parent
                    text: modelData.label
                    color: "#ededf2"
                    font.family: "Inter"
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                MouseArea {
                    id: powerArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.runPower(modelData.action)
                }
            }
        }
    }
}
