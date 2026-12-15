// Corners.qml  -  rounds the corners of whatever is underneath it.
//
// Qt can't clip an Image to rounded corners without a shader effect, so we
// paint solid "inverse corners" in the surface colour on top instead. Put it
// over an Image, give it the colour of what's BEHIND the image.

import QtQuick
import QtQuick.Shapes

Shape {
    id: root
    property real radius: Theme.radiusMd
    property color color: Theme.surfaceRaised

    layer.enabled: true
    layer.samples: 4

    // One filled corner piece. (cx, cy) is the corner, dx/dy point inward.
    component Corner: ShapePath {
        property real cx: 0
        property real cy: 0
        property int dx: 1
        property int dy: 1
        fillColor: root.color
        strokeColor: "transparent"
        strokeWidth: 0
        startX: cx
        startY: cy
        PathLine { x: cx + dx * root.radius; y: cy }
        PathArc {
            x: cx; y: cy + dy * root.radius
            radiusX: root.radius; radiusY: root.radius
            direction: (dx * dy > 0) ? PathArc.Counterclockwise : PathArc.Clockwise
        }
        PathLine { x: cx; y: cy }
    }

    Corner { cx: 0;          cy: 0;           dx:  1; dy:  1 }
    Corner { cx: root.width; cy: 0;           dx: -1; dy:  1 }
    Corner { cx: 0;          cy: root.height; dx:  1; dy: -1 }
    Corner { cx: root.width; cy: root.height; dx: -1; dy: -1 }
}
