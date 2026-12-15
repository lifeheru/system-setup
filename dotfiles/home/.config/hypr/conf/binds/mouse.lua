-- binds/mouse.lua  -  moving and resizing with the pointer.
--
--   SUPER + left-drag     move a window
--   SUPER + right-drag    resize a window   (touchpad: two-finger click and drag)
--   SUPER + scroll        switch workspace  (touchpad: two fingers)

local util = require("conf.binds.util")
local mod, safe = util.mod, util.safe

hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })

safe(mod .. " + mouse:273", function() return hl.dsp.window.resize() end, { mouse = true })

safe(mod .. " + mouse_down", function() return hl.dsp.focus({ workspace = "e+1" }) end)
safe(mod .. " + mouse_up",   function() return hl.dsp.focus({ workspace = "e-1" }) end)
