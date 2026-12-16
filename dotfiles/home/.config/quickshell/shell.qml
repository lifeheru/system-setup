// shell.qml  -  entry point. Quickshell loads THIS file first.
//
// THE BOOKSHELF (what lives where):
//
//   shell.qml        you are here: starts the island
//   Island.qml       the island window: layout + wiring (no logic of its own)
//
//   core/            the foundations everything else builds on
//     Theme.qml        every colour, size, font and animation number
//     IslandState.qml  the brain: what is open, when it opens / closes
//     Spring.qml       the spring animation used for all movement
//     Page.qml         base for views: fades in and out
//     Label.qml        text with the shell's font and colours
//     Icon.qml         draws one icon     (Icons.qml = the icon shapes)
//     Corners.qml      rounds the corners of a picture
//   components/      small reusable controls: Tile, SliderBar, ShortcutButton,
//                    Segmented, Switch, ActionButton, SignalBars
//   services/        things that run in the background
//                      Settings (remembers your choices), Screens (which monitor),
//                      Recorder (screen recording)
//   views/           one file per panel the island can show
//                      Clock, Controls, Launcher, Clipboard, Wallpaper,
//                      Wifi, Bluetooth, Screenshot, Recorder, Screens,
//                      Help (keys), Power, Tray
//   icons/           the Lucide SVGs   (tools/gen-icons.py turns them into core/Icons.qml)
//   tools/           helper scripts: restart.sh, doctor.sh, wifi.sh, screenshot.sh,
//                    record.sh, set-wallpaper.sh, gen-icons.py
//
//@ pragma UseQApplication
import Quickshell

ShellRoot {
    // The island (clock pill / control center).
    Island {}

    // Notification popups (top-right) + the org.freedesktop.Notifications
    // daemon. Separate window so popups never resize the island.
    NotificationsWindow {}

    // The file manager (Super + E or the Files button in the control center).
    // A separate, larger overlay: a centered card over a dimmed backdrop.
    FilesWindow {}

    // Full settings surface (Super + Shift + S or qs ipc call settings open).
    SettingsWindow {}
}
