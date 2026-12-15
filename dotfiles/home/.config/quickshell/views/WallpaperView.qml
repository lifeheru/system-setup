// WallpaperView.qml  -  the wallpaper picker.
//
// A horizontal carousel of pictures: the middle one is the biggest, its
// neighbours step down in size and brightness and fade out at the edges.
// Click a picture to move to it, click the middle one to use it. Your choice changes the desktop at once
// (through hyprpaper) and is saved by tools/set-wallpaper.sh, so a logout
// keeps it.
//
// Keyboard: Left/Right (or Ctrl + H / L) move, Enter uses the middle picture, Escape closes.
// Mouse wheel also moves the strip.
//
// Add pictures: drop a .jpg/.png/.webp file into ~/Pictures/wallpapers and open
// this picker again.

import Quickshell
import Quickshell.Io
import QtQuick
import "../core"

Page {
    id: root

    signal closeRequested()

    // Where the pictures live. Change this if your folder is elsewhere.
    readonly property string wallDir: "/home/heru/Pictures/wallpapers"
    readonly property string setter: "/home/heru/.config/quickshell/tools/set-wallpaper.sh"

    property var images: []              // file names, not full paths
    property string current: ""          // full path of the picture in use
    property string query: ""            // the search field text

    // What the strip shows: names that match the search text.
    readonly property var shown: {
        const q = root.query.trim().toLowerCase()
        if (q === "") return root.images
        return root.images.filter(name => name.toLowerCase().includes(q))
    }

    // Which picture is in the middle (a whole number), and the same thing as a
    // smoothly animated decimal. Every card works out its own size, position
    // and brightness from (its index - pos), so the carousel glides.
    property int index: 0
    property real pos: index
    Behavior on pos {
        NumberAnimation {
            duration: Theme.reducedMotion ? 0 : 280
            easing.type: Easing.OutCubic
        }
    }

    readonly property string shownName: {
        const name = root.shown[root.index]
        return name ? name : ""
    }

    // ---- Carousel shape ---------------------------------------------------
    // Values for "0 steps from the middle", "1 step", "2 steps"... Between
    // steps they are blended, so cards change smoothly while sliding.
    readonly property real cardW: 172
    readonly property real cardH: 106
    readonly property var widths: [172, 118, 104, 100, 100, 100]
    readonly property var offsets: [0, 159, 284, 400, 514, 628]   // centre-to-centre, 14px gaps
    readonly property var fades:  [1, 0.55, 0.45, 0.3, 0.18, 0.1]

    function sample(table, a) {
        const last = table.length - 1
        if (a >= last) return table[last]
        const i = Math.floor(a)
        return table[i] + (table[i + 1] - table[i]) * (a - i)
    }
    function offsetOf(d) {
        const a = Math.abs(d)
        const v = a >= 5 ? offsets[5] + (a - 5) * 114 : sample(offsets, a)
        return d < 0 ? -v : v
    }

    // Move the strip to the picture in use, once both lists are known.
    // (The two commands below finish in any order, so either one may call this.)
    function jumpToCurrent() {
        if (root.images.length === 0 || root.current === "") return
        const here = root.current.split("/").pop()
        const at = root.shown.indexOf(here)
        if (at >= 0 && at !== root.index) root.index = at
    }

    // Island.qml calls this when the picker opens, so the keys work at once.
    // Focus the search field, so you can type at once. Arrow keys and Enter
    // work from there too.
    function grabFocus() {
        search.forceActiveFocus()
    }

    function move(delta) {
        if (root.shown.length === 0) return
        const next = root.index + delta
        root.index = Math.max(0, Math.min(root.shown.length - 1, next))
    }

    function apply(name) {
        if (!name) return
        root.current = root.wallDir + "/" + name
        Quickshell.execDetached(["/bin/sh", root.setter, root.current])
    }

    // Read the folder and the current picture every time the picker opens,
    // so pictures added since last time show up.
    onActiveChanged: {
        if (!active) return
        listImages.running = true
        readCurrent.running = true
    }

    // ---- Reading from the system -----------------------------------------
    Process {
        id: listImages
        command: ["sh", "-c",
            "ls -1 '" + root.wallDir + "' | grep -Ei '\\.(jpg|jpeg|png|webp)$' | sort"]
        stdout: StdioCollector {
            onStreamFinished: {
                const names = this.text.split("\n").filter(line => line.length > 0)
                root.images = names
                // Start on the picture that is showing now.
                root.jumpToCurrent()
            }
        }
    }

    Process {
        id: readCurrent
        command: ["sh", "-c", "cat \"$HOME/.config/hypr/.wallpaper\" 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const path = this.text.trim()
                if (path.length > 0) {
                    root.current = path
                    root.jumpToCurrent()
                }
            }
        }
    }

    // ---- Search row -------------------------------------------------------
    // Flat, like the launcher: icon, text, a tag on the right and a hairline.
    // The caret is the only blue here.
    Item {
        id: searchBox
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: 46

        Icon {
            id: searchIcon
            anchors.left: parent.left
            anchors.leftMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            name: "search"
            size: 15
            color: Theme.textSecondary
        }

        TextInput {
            id: search
            anchors.fill: parent
            anchors.leftMargin: 24 + 15 + 12
            anchors.rightMargin: 90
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

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Search wallpapers..."
                color: Theme.textSecondary
                font.pixelSize: Theme.fsBody
                visible: search.text === ""
            }

            onTextChanged: {
                root.query = text
                root.index = 0
            }

            Keys.onEscapePressed: root.closeRequested()
            Keys.onLeftPressed: root.move(-1)
            Keys.onRightPressed: root.move(1)
            // No arrow keys (60% keyboard)? Ctrl + H = left, Ctrl + L = right.
            Keys.onPressed: (event) => {
                if (!(event.modifiers & Qt.ControlModifier)) return
                if (event.key === Qt.Key_H)      { root.move(-1); event.accepted = true }
                else if (event.key === Qt.Key_L) { root.move(1);  event.accepted = true }
            }
            Keys.onReturnPressed: root.apply(root.shownName)
            Keys.onEnterPressed: root.apply(root.shownName)
        }

        // The folder / collection name, like a category label on the right.
        Label {
            anchors.right: parent.right
            anchors.rightMargin: 24
            anchors.verticalCenter: parent.verticalCenter
            text: "all"
            color: Theme.textSecondary
            font.pixelSize: Theme.fsCaption
            font.weight: Font.DemiBold
            font.letterSpacing: 0.2
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.leftMargin: 22
            anchors.rightMargin: 22
            height: 1
            color: Theme.separator
        }
    }

    // ---- The carousel -----------------------------------------------------
    Item {
        id: strip
        anchors.top: searchBox.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: footer.top
        anchors.leftMargin: 22          // cards are cut off here, like the reference
        anchors.rightMargin: 22
        clip: true

        // Two-finger scroll on a touchpad (sideways OR up/down) and the mouse
        // wheel. A touchpad sends MANY tiny scroll events, so we add them up
        // and move one picture per "notch" instead of flying past everything.
        WheelHandler {
            id: wheel
            property real carry: 0
            onWheel: (event) => {
                const dx = event.angleDelta.x
                const dy = event.angleDelta.y
                carry += (Math.abs(dx) > Math.abs(dy)) ? -dx : -dy
                while (carry >= 120)  { root.move(1);  carry -= 120 }
                while (carry <= -120) { root.move(-1); carry += 120 }
                event.accepted = true
            }
        }

        Label {
            anchors.centerIn: parent
            visible: root.shown.length === 0
            text: "No pictures found"
            color: Theme.textSecondary
            font.pixelSize: Theme.fsSmall
        }

        Repeater {
            model: root.shown

            delegate: Item {
                id: card
                required property string modelData
                required property int index

                readonly property string path: root.wallDir + "/" + card.modelData
                readonly property bool chosen: root.current === card.path
                readonly property real d: card.index - root.pos
                readonly property real a: Math.abs(d)
                readonly property bool near: a < 4.2     // far cards aren't even loaded

                visible: near

                // Every card is drawn at the biggest size and SCALED down, so
                // nothing has to be re-laid-out while the carousel moves.
                width: root.cardW
                height: root.cardH
                x: strip.width / 2 + root.offsetOf(d) - width / 2
                y: (strip.height - height) / 2
                scale: root.sample(root.widths, a) / root.cardW
                z: 10 - a

                Rectangle {
                    id: frame
                    anchors.fill: parent
                    radius: 16
                    color: Theme.surfaceAlt

                    Image {
                        anchors.fill: parent
                        source: card.near ? "file://" + card.path : ""
                        sourceSize: Qt.size(344, 212)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                    }

                    // Dimming: a layer of the island's own colour over the picture.
                    // (Fading the whole card would let the picture's square
                    // corners show through the rounded mask.)
                    Rectangle {
                        anchors.fill: parent
                        color: Theme.surfaceRaised
                        opacity: 1 - root.sample(root.fades, card.a)
                    }

                    // Rounds the picture's corners (see Corners.qml).
                    Corners {
                        anchors.fill: parent
                        radius: frame.radius
                        color: Theme.surfaceRaised
                    }

                    // The picture in use: one small dot, top right. No border.
                    Rectangle {
                        visible: card.chosen
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        width: 8
                        height: 8
                        radius: 4
                        color: Theme.accent
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (card.index === root.index) root.apply(card.modelData)
                        else root.index = card.index
                    }
                }
            }
        }
    }

    // ---- Footer: file name on the left, position on the right ------------
    Item {
        id: footer
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.leftMargin: 24
        anchors.rightMargin: 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 14
        height: 16

        Label {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 80
            text: root.shownName
            elide: Text.ElideMiddle
            color: Theme.textSecondary
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.2
        }

        Label {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: root.shown.length === 0 ? "0/0"
                  : (root.index + 1) + "/" + root.shown.length
            color: Theme.textSecondary
            font.pixelSize: Theme.fsCaption
            font.letterSpacing: 0.2
        }
    }
}
