-- binds/session.lua  -  leaving your desktop.
--
--   SUPER + SHIFT + L   lock the screen
--   SUPER + M           exit Hyprland (log out)
--
-- (The same actions, plus sleep / reboot / power off, are in the island's
-- power menu: SUPER + SHIFT + E, or the Power button in the control center.)

local apps = require("conf.programs")
local mod  = require("conf.binds.util").mod

hl.bind(mod .. " + SHIFT + L", hl.dsp.exec_cmd(apps.lock))

-- Exit Hyprland. With the Lua config, `hyprctl dispatch exit` does nothing: the
-- dispatcher has to be written in Lua, as below. If hyprshutdown is installed
-- it closes your apps politely first.
hl.bind(mod .. " + M", hl.dsp.exec_cmd(
    "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"
))
