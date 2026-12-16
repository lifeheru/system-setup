# Quickshell: the island

A clock pill that grows into a launcher, control center, clipboard history,
wallpaper picker, Wi-Fi and Bluetooth managers, screenshot and recording tools,
a monitor chooser, a keys cheat sheet, a power menu or the tray, then shrinks back.
Super + E opens the matching small file manager in its own centered card.
Hover the pill or click it, then use the round shortcut buttons in the control
center, so everything works with just a touchpad. Keybinds are in `hypr/README.md`.

## Where things are
```
shell.qml        starts the island
Island.qml       the window: draws the island and wires the views together
FilesWindow.qml  the file manager (Super + E): a centered card over a dim backdrop
core/            Theme (all colours/sizes), IslandState (when it opens/closes),
                 Spring, Page, Label, Icon + Icons, Corners
components/      Tile, SliderBar, ShortcutButton, Segmented, Switch, ActionButton, SignalBars,
                 NotificationCard (one notification popup)
services/        Settings (remembers your choices), Screens (which monitor), Recorder,
                 Notifications (the notification daemon + history),
                 Files (the file manager's current folder + open state)
files/           FileModel (one folder), FileRow, ToolbarButton, PromptOverlay,
                 Format (sizes and dates)
views/           Clock, Controls, Launcher, Clipboard, Wallpaper, Wifi, Bluetooth,
                 Screenshot, Recorder, Screens, Help, Power, Tray, Notifications
icons/           Lucide SVGs         (python3 tools/gen-icons.py -> core/Icons.qml)
tools/           restart.sh  doctor.sh  wifi.sh  screenshot.sh  record.sh
                 set-wallpaper.sh  gen-icons.py  files.py
```

## Everyday
* Restart the shell after editing (safe to run any number of times):
  `~/.config/quickshell/tools/restart.sh`
* Check what is installed and what is missing: `~/.config/quickshell/tools/doctor.sh`
* Your choices (light/dark, which monitor) are saved in
  `~/.local/state/quickshell/settings.json`
* Colours, sizes, fonts, animation feel: `~/.config/apple-theme/tokens.json`
  (`core/Theme.qml` is generated from it; run `apple-theme/apply.sh --reload`
  after changing it)
* Light / dark live: `qs ipc call island setTheme light|dark|toggle`
* When panels open/close: the rules are written at the top of `core/IslandState.qml`

## Files (Super + E)
A small file manager that matches the island: places in the sidebar, breadcrumbs,
folders first, search, rename, new folder, move to Trash, copy path, and removable
drives. USB volumes appear in **Devices** when plugged in; click to mount/open and
use the eject icon to unmount safely and power the drive off. Persian/Arabic
filenames use Noto Sans Arabic when installed and remain right-aligned; the rest of
the interface stays English. It opens as a centered card over a dimmed backdrop on
the monitor you are using, so it needs no Hyprland float/size rules. Click outside
or press Escape to close.

```
qs ipc call files toggle
qs ipc call files open ~/Pictures
qs ipc call files close
```

Keyboard: Enter opens, Backspace goes up, `/` (or just typing) searches, arrows
or `Ctrl + J/K` move, `Ctrl + N` new folder, `Ctrl + R` rename, `Delete` or
`Ctrl + D` moves to Trash, `Ctrl + H` shows hidden files.

It needs `python3` (folder listing + the freedesktop trash), `xdg-open` (opening
files), `xdg-user-dir` (sidebar places), `wl-copy` (copy path), `lsblk` (removable
drive discovery), and `udisksctl`/UDisks2 (mount and safe eject). A Persian-capable
font such as Noto Sans Arabic is used when available. The last folder is remembered
in `settings.json`. `tools/files.py` is the only helper; there is no database and
no indexing.

## Programs it uses
`brightnessctl` (brightness), `NetworkManager` (Wi-Fi), `bluez` (Bluetooth),
`cliphist` + `wl-clipboard` (clipboard history), `grim` + `slurp` (screenshots),
`wf-recorder` (screen recording), `jq` (window screenshots, two monitors),
`hyprpaper` (wallpaper), `hyprlock` (lock).

Notifications are built in: Quickshell owns `org.freedesktop.Notifications`
(see `services/Notifications.qml`), so no separate daemon is needed.
Popups appear top-right for 5 s (hover pauses), four at a time; the rest go to
the Alerts panel (`Super + N`). Clicking a popup runs the app's default action
(e.g. opens the page in a browser), its buttons run their own action, and the X
just closes it.

Missing ones only disable their own feature; `tools/doctor.sh` lists them.


## Skyglass — Azure Reverie

The current design is **Skyglass — Azure Reverie**: near-black rounded island
surfaces over a bright sky palette, with cloud-white text, periwinkle-blue
selection/focus states, and restrained pastel status colours. The colors,
radii, typography and animation values are generated from
`~/.config/apple-theme/tokens.json`; change the tokens there rather than
editing generated QML or app themes by hand.

To update the installed shell after pulling changes in the setup repository,
run `bash scripts/update.sh` from the cloned repository. It backs up the
existing home configs, reapplies the desktop files, regenerates the palette,
and restarts Quickshell. Use `bash scripts/update.sh --full` when package or
application installer definitions changed too.

## Settings window

Open the Skyglass settings window with **Super + Shift + S** or:

```sh
qs ipc call settings open
qs ipc call settings close
qs ipc call settings toggle
```

The panel includes Bar & Island geometry, Media, Clock & Date, Appearance,
Motion, Launcher, Notifications, Control Center, Lock Screen and System
sections. Island dimensions, clock format, dark/light choice, reduced-motion
preference and launcher search behavior are live settings saved in
`~/.local/state/quickshell/settings.json`.


The compact month calendar is available with **Super + Shift + K** or
`qs ipc call island toggle calendar`. The control center includes a Focus
(do-not-disturb) tile and a Night Light toggle powered by `wlsunset`, using a
manual 06:00–18:00 day schedule that can be changed in ControlsView.qml.

The Appearance page includes a searchable palette picker for Skyglass, Ariadne,
Catppuccin, Everblush, Everforest and Gruvbox. Selecting one regenerates the
colors across supported apps and stores the choice outside the setup checkout.

In **Settings → System**, **Check for Updates** reports pending GitHub
commits and **Update Setup** applies the latest desktop configuration in a
terminal. The first time, update your checkout and run
`bash scripts/update.sh` once so the update launcher is installed. Use
`bash scripts/update.sh --full` when package, app or userland installer
definitions changed.
