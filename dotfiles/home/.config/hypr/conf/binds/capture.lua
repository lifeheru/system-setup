-- binds/capture.lua  -  screenshots. NO Print Screen KEY NEEDED (60% keyboards).
--
--   SUPER + SHIFT + P     region: drag a box on the screen
--   SUPER + CTRL  + P     the whole screen you're working on
--   SUPER + ALT   + P     the window that has focus
--   SUPER + SHIFT + A     open the screenshot panel in the island (point and click)
--   Print / SHIFT + Print for keyboards that do have the key
--
-- Every screenshot is saved in ~/Pictures/Screenshots AND copied to the
-- clipboard, so you can paste it straight away with Ctrl + V.
-- (The work is done by quickshell/tools/screenshot.sh.)

local apps = require("conf.programs")
local mod  = require("conf.binds.util").mod

local function shot(what) return hl.dsp.exec_cmd(apps.capture .. " " .. what) end

hl.bind(mod .. " + SHIFT + P", shot("region"))
hl.bind(mod .. " + CTRL + P",  shot("screen"))
hl.bind(mod .. " + ALT + P",   shot("window"))

hl.bind("Print",         shot("screen"))
hl.bind("SHIFT + Print", shot("region"))
