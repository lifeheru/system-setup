-- binds/workspaces.lua  -  workspaces and the scratchpad.
--
--   SUPER + 1..0            go to workspace 1..10
--   SUPER + SHIFT + 1..0    send the window to workspace 1..10
--   SUPER + TAB             back to the previous workspace
--   SUPER + S               show / hide the scratchpad
--   SUPER + SHIFT + S       send the window to the scratchpad
--   (3-finger swipe and SUPER + scroll also switch workspaces, see input.lua
--    and binds/mouse.lua)

local util = require("conf.binds.util")
local mod, safe = util.mod, util.safe

for i = 1, 10 do
    local key = i % 10                      -- workspace 10 is the "0" key
    hl.bind(mod .. " + " .. key,            hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. key,    hl.dsp.window.move({ workspace = i }))
end

safe(mod .. " + TAB", function()
    return hl.dsp.focus({ workspace = "previous" })
end)

-- Scratchpad: a hidden workspace for a window you want one key away.
hl.bind(mod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))
