// Icon.qml  -  the one icon component (Lucide icons, ISC licence).
//
//     Icon { name: "wifi"; size: 18; color: Theme.textPrimary }
//
// How it works: Qt's SVG renderer can't be trusted to tint `currentColor`, so
// the icon shapes are stored as path strings in Icons.qml (generated from
// icons/*.svg by tools/gen-icons.py) and drawn with QtQuick.Shapes. Because
// they're drawn as strokes, `color` just works, and everything is local, with
// no network and no image files at runtime.
//
// Add an icon: drop a Lucide SVG into icons/ and run  python3 tools/gen-icons.py

import QtQuick
import QtQuick.Shapes

Item {
    id: root

    property string name: ""
    property color color: Theme.textPrimary
    property real size: 18
    property real strokeWidth: 2      // on Lucide's 24px grid

    implicitWidth: size
    implicitHeight: size

    readonly property var paths: Icons.paths[name] || []

    // Smooths the edges of the strokes (Shape has no antialiasing of its own).
    layer.enabled: true
    layer.samples: 4

    // BUG FIX: the smoothing above draws the icon into a cached picture, and
    // that picture was not refreshed when `name` changed while running (so the
    // Wi-Fi, mute, charging and record icons kept showing their old shape).
    // Turning the cache off and on again forces a fresh one.
    onPathsChanged: {
        layer.enabled = false
        layer.enabled = true
    }

    Item {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft

        Repeater {
            model: root.paths

            delegate: Shape {
                id: piece
                required property string modelData
                width: 24
                height: 24

                ShapePath {
                    strokeColor: root.color
                    strokeWidth: root.strokeWidth
                    fillColor: "transparent"
                    capStyle: ShapePath.RoundCap
                    joinStyle: ShapePath.RoundJoin

                    PathSvg { path: piece.modelData }
                }
            }
        }
    }
}
