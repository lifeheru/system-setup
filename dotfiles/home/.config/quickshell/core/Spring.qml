// Spring.qml  -  our one reusable animation.
//
// Use it inside a Behavior:
//
//     Behavior on width { Spring {} }
//
// Now whenever `width` changes, it doesn't jump, it springs there.
//
// WHY A SPRING (this is the key idea from the Apple design guide):
// a normal animation has a fixed duration, so if you change your mind halfway
// it has to finish or restart with a visible jerk. A spring always starts from
// wherever the value is RIGHT NOW and keeps its current speed. So you can click
// open, then click close mid-way, and it smoothly turns around. That property
// is called being "interruptible".

import QtQuick

SpringAnimation {
    spring: Theme.springStiffness
    damping: Theme.springDamping

    // `epsilon` = "stop when we're this close to the target".
    // 0.25 is right for pixels. For tiny values like scale (0.95 -> 1)
    // we override it with something much smaller where we use it.
    epsilon: 0.25
}
