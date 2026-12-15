// PromptOverlay.qml  -  the small sheet used for rename, new folder and trash.
//
// It sits above the file list inside the window's card. The window decides what
// the words mean; this file only draws the sheet and reports the typed name.
//
//   mode: "rename" | "newfolder" | "trash"
//
// Enter confirms, Escape (or clicking outside the sheet) cancels.

import QtQuick
import "../core"

Item {
    id: root

    property string mode: ""
    property string entryName: ""
    property bool entryIsDir: false
    property string errorText: ""

    signal confirmed(string text)
    signal cancelled()
    signal edited()

    anchors.fill: parent
    visible: mode !== ""
    z: 100

    readonly property bool asking: mode === "trash"
    readonly property string title:
        mode === "rename" ? "Rename"
        : mode === "newfolder" ? "New folder"
        : "Move to Trash"
    readonly property string okText:
        mode === "rename" ? "Rename"
        : mode === "newfolder" ? "Create"
        : "Trash"

    onVisibleChanged: if (visible) prepare()
    onModeChanged: if (visible) prepare()

    function prepare() {
        if (root.asking) {
            keyCatcher.forceActiveFocus()
            return
        }

        input.text = root.mode === "rename" ? root.entryName : "New folder"
        Qt.callLater(() => {
            input.forceActiveFocus()
            if (root.mode === "rename" && !root.entryIsDir) {
                const dot = input.text.lastIndexOf(".")
                if (dot > 0) input.select(0, dot)
                else input.selectAll()
            } else {
                input.selectAll()
            }
        })
    }

    // Clicking the dimmed area cancels, clicking the sheet does nothing.
    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, Theme.dark ? 0.45 : 0.22)

        MouseArea {
            anchors.fill: parent
            onClicked: root.cancelled()
        }
    }

    Rectangle {
        id: sheet

        anchors.centerIn: parent
        width: Math.min(380, root.width - 48)
        height: body.implicitHeight + 44
        radius: Theme.radiusLg + 2
        color: Theme.surfaceRaised
        border.width: 1
        border.color: Theme.separator

        // Swallow clicks on the sheet so they don't reach the dimmer.
        MouseArea { anchors.fill: parent }

        // For the trash question there is no text field, so this invisible
        // item takes the keyboard: Enter confirms, Escape cancels.
        Item {
            id: keyCatcher
            anchors.fill: parent
            focus: !root.asking ? false : true

            Keys.onReturnPressed: root.confirmed("")
            Keys.onEnterPressed: root.confirmed("")
            Keys.onEscapePressed: root.cancelled()
        }

        Column {
            id: body
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            anchors.topMargin: 22
            spacing: 10

            Label {
                width: parent.width
                text: root.title
                font.pixelSize: Theme.fsHeadline
                font.weight: Font.DemiBold
            }

            Label {
                width: parent.width
                visible: root.asking
                text: "\"" + root.entryName + "\" will be moved to the Trash.\nYou can restore it later."
                color: Theme.textSecondary
                font.pixelSize: Theme.fsSmall
                lineHeight: 1.25
                wrapMode: Text.WordWrap
            }

            Rectangle {
                width: parent.width
                height: 38
                radius: 10
                visible: !root.asking
                color: Theme.surfaceAlt
                border.width: input.activeFocus ? 1 : 0
                border.color: Theme.accent

                TextInput {
                    id: input
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    color: Theme.textPrimary
                    selectionColor: Theme.accentFill
                    selectedTextColor: Theme.accentText
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fsBody
                    clip: true

                    cursorDelegate: Rectangle {
                        width: 2
                        radius: 1
                        color: Theme.accent
                    }

                    onTextChanged: root.edited()
                    Keys.onReturnPressed: root.confirmed(input.text)
                    Keys.onEnterPressed: root.confirmed(input.text)
                    Keys.onEscapePressed: root.cancelled()
                }
            }

            Label {
                width: parent.width
                visible: root.errorText !== ""
                text: root.errorText
                color: Theme.dangerText
                font.pixelSize: Theme.fsSmall
                wrapMode: Text.WordWrap
            }

            Row {
                anchors.right: parent.right
                spacing: 8

                PillButton {
                    text: "Cancel"
                    onClicked: root.cancelled()
                }

                PillButton {
                    text: root.okText
                    primary: !root.asking
                    danger: root.asking
                    onClicked: root.confirmed(input.text)
                }
            }
        }
    }

    component PillButton: Rectangle {
        id: button

        property string text: ""
        property bool primary: false
        property bool danger: false

        signal clicked()

        width: Math.max(76, label.implicitWidth + 28)
        height: 30
        radius: 15
        color: danger
            ? (area.containsMouse ? Theme.danger : Theme.dangerFill)
            : primary
                ? (area.containsMouse ? Theme.accentHover : Theme.accentFill)
                : (area.containsMouse ? Theme.border : Theme.surfaceAlt)
        Behavior on color { ColorAnimation { duration: Theme.fadeMs } }

        Label {
            id: label
            anchors.centerIn: parent
            text: button.text
            color: (button.primary || button.danger) ? Theme.accentText : Theme.textPrimary
            font.pixelSize: Theme.fsSmall
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: button.clicked()
        }

        Accessible.role: Accessible.Button
        Accessible.name: button.text
    }
}
