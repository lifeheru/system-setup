// Page.qml  -  base for every view that lives inside the island.
//
// A Page is just an Item that fades in when `active` is true and fades out
// when it's false. Our views (clock, launcher, controls, power, tray) all start
// with `Page { ... }` instead of `Item { ... }`, so they get the fade for free.
//
// Fading is allowed even in "reduced motion": it isn't vestibular movement.

import QtQuick

Item {
    property bool active: false

    opacity: active ? 1 : 0

    // Hidden only once fully faded out (costs nothing then). It becomes visible
    // the instant `active` turns on, so keyboard focus can be given right away.
    visible: active || opacity > 0.01
    enabled: active              // and can't be clicked while invisible

    Behavior on opacity {
        NumberAnimation {
            duration: Theme.fadeMs
            easing.type: Easing.OutCubic
        }
    }
}
