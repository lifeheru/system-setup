// Label.qml  -  the one text component. A normal Text, but with the shell's
// font family, colour and size already applied. Use `Label { text: "..." }`
// everywhere instead of `Text`, and override only what differs.

import QtQuick

Text {
    color: Theme.textPrimary
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fsBody
}
