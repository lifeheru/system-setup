# Hyprland config

`hyprland.lua` is the only file Hyprland reads. It loads everything in `conf/`,
one topic per file. To change something, open the file named after it.

```
hyprland.lua            the table of contents (loads the shelves below)
hyprpaper.conf          your wallpaper (the island's picker rewrites it)
conf/
  programs.lua          YOUR default apps: terminal, browser, files, lock...
  env.lua               environment variables
  monitors.lua          screens
  input.lua             keyboard, touchpad, gestures
  appearance.lua        gaps, borders, rounding, shadow (generated)
  animations.lua        how things move
  layouts.lua           dwindle / master / scrolling
  misc.lua              small switches
  rules.lua             window / layer / workspace rules
  permissions.lua       security settings
  autostart.lua         what starts at login
  binds/
    apps.lua  shell.lua  capture.lua  windows.lua  workspaces.lua  monitors.lua
    mouse.lua  resize.lua  media.lua  session.lua   (util.lua = helpers)
```

If a file has a typo, only that file is skipped and you get a notification;
everything else still loads. After editing: `hyprctl reload`.

## Keybinds   (Super = the Windows key)

**Nothing below needs Print Screen, arrow keys, F-keys or media keys,** so it
all works on a 60% keyboard. (The normal keys still work too.)

**Apps and windows**
| Keys | Does |
|---|---|
| Super + Q / Return | terminal |
| Super + B / E | browser / files (the QuickShell file window) |
| Super + C | close window |
| Super + V | float / tile |
| Super + F | fullscreen |
| Super + H J K L (or arrows) | focus left / down / up / right |
| Super + Shift + arrows | move the window |
| Super + left-drag / right-drag | move / resize with the pointer |
| Alt + R | keyboard resize mode (H J K L, Esc to leave) |

**The island**  (everything also works with the pointer / touchpad)
| Keys | Does |
|---|---|
| Super + R / Space | apps |
| Super + N | notification history |
| Super + Shift + C | control center |
| Super + Shift + V | clipboard history |
| Super + Shift + W | wallpapers |
| Super + Shift + N | Wi-Fi |
| Super + Ctrl + B | Bluetooth |
| Super + Shift + E | power menu |
| Super + Shift + B | system tray |
| Super + Shift + / | keys cheat sheet (the ? key) |

**Screenshots and recording**
| Keys | Does |
|---|---|
| Super + Shift + P | screenshot: region |
| Super + Ctrl + P | screenshot: whole screen |
| Super + Alt + P | screenshot: window |
| Super + Shift + A | screenshot panel |
| Super + Shift + R | recording panel |
| Super + Ctrl + R | start / stop recording |

**Workspaces and monitors**
| Keys | Does |
|---|---|
| Super + 1 ... 0 | go to workspace |
| Super + Shift + 1 ... 0 | send the window there |
| Super + Tab | previous workspace |
| Super + , / . | focus the other monitor |
| Super + Shift + , / . | send the window to the other monitor |
| Super + Shift + I | island to the next monitor |
| Super + Alt + I | island follows you on/off |
| Super + Shift + D | monitor panel |
| Super + Shift + S | Skyglass Settings |

**Sound, light, music (no Fn keys)**
| Keys | Does |
|---|---|
| Super + ] / [ | volume up / down |
| Super + \\ | mute |
| Super + Shift + ] / [ | brightness up / down |
| Super + Alt + ] / [ | next / previous song |
| Super + Alt + \\ | play / pause |

**Session**
| Keys | Does |
|---|---|
| Super + Shift + L | lock |
| Super + M | exit Hyprland |
