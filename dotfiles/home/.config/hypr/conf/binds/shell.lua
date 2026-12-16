-- binds/shell.lua  -  the island (Quickshell).
--
-- Every one of these can ALSO be done with the pointer / touchpad: hover or
-- click the clock pill, then use the round shortcut buttons.
--
--   SUPER + R / SPACE     app launcher
--   SUPER + SHIFT + C     control center
--   SUPER + SHIFT + V     clipboard history
--   SUPER + SHIFT + W     wallpaper picker
--   SUPER + SHIFT + R     screen recording panel
--   SUPER + CTRL  + R     start / stop a full-screen recording at once
--   SUPER + SHIFT + E     power menu (sleep, exit, lock, reboot, off)
--   SUPER + SHIFT + B     system tray
--   SUPER + SHIFT + N     Wi-Fi manager
--   SUPER + CTRL  + B     Bluetooth manager
--   SUPER + SHIFT + A     screenshot panel (the quick keys are in binds/capture.lua)
--   SUPER + SHIFT + /     keyboard cheat sheet (the ? key)
--   SUPER + SHIFT + D     which monitor the island lives on
--   SUPER + SHIFT + I     send the island to the next monitor
--   SUPER + ALT   + I     "follow me": the island moves to the monitor you're using

local mod = require("conf.binds.util").mod

local function island(what) return hl.dsp.exec_cmd("qs ipc call island " .. what) end

hl.bind(mod .. " + R",             island("toggle launcher"))
hl.bind(mod .. " + SPACE",         island("toggle launcher"))
hl.bind(mod .. " + N",             island("toggle notifications"))
hl.bind(mod .. " + SHIFT + C",     island("toggle controls"))
hl.bind(mod .. " + SHIFT + V",     island("toggle clipboard"))
hl.bind(mod .. " + SHIFT + W",     island("toggle wallpapers"))
hl.bind(mod .. " + SHIFT + R",     island("toggle recorder"))
hl.bind(mod .. " + CTRL + R",      island("recordToggle"))
hl.bind(mod .. " + SHIFT + E",     island("toggle power"))
hl.bind(mod .. " + SHIFT + B",     island("toggle tray"))
hl.bind(mod .. " + SHIFT + N",     island("toggle wifi"))
hl.bind(mod .. " + CTRL + B",      island("toggle bluetooth"))
hl.bind(mod .. " + SHIFT + A",     island("toggle screenshot"))
hl.bind(mod .. " + SHIFT + slash", island("toggle help"))
hl.bind(mod .. " + SHIFT + D",     island("toggle screens"))
hl.bind(mod .. " + SHIFT + S",     hl.dsp.exec_cmd("qs ipc call settings toggle"))
hl.bind(mod .. " + SHIFT + K",     island("toggle calendar"))
hl.bind(mod .. " + SHIFT + I",     island("moveScreen next"))
hl.bind(mod .. " + ALT + I",       island("toggleFollow"))
