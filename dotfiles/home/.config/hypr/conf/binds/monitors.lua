-- binds/monitors.lua  -  working with two (or more) monitors.
--
--   SUPER + ,  /  .             move focus to the previous / next monitor
--   SUPER + SHIFT + ,  /  .     send the window to the previous / next monitor
--
-- (Moving the ISLAND to another monitor is in binds/shell.lua:
--  SUPER + SHIFT + I, or SUPER + ALT + I for "follow me".)
-- Plug-in layout and positions: conf/monitors.lua.

local util = require("conf.binds.util")
local mod, safe = util.mod, util.safe

safe(mod .. " + comma",  function() return hl.dsp.focus({ monitor = "-1" }) end)
safe(mod .. " + period", function() return hl.dsp.focus({ monitor = "+1" }) end)

safe(mod .. " + SHIFT + comma",  function() return hl.dsp.window.move({ monitor = "-1" }) end)
safe(mod .. " + SHIFT + period", function() return hl.dsp.window.move({ monitor = "+1" }) end)
