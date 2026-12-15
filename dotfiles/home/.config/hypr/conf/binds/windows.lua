-- binds/windows.lua  -  close, float, fullscreen, move focus, move windows.
--
--   SUPER + C            close the window
--   SUPER + V            float / tile
--   SUPER + F            fullscreen
--   SUPER + P / T        pseudo-tile / flip the split direction
--   SUPER + H J K L      focus left / down / up / right   (arrow keys work too)
--   SUPER + SHIFT + arrows   move the window in that direction

local util = require("conf.binds.util")
local mod, safe = util.mod, util.safe

hl.bind(mod .. " + C", hl.dsp.window.close())
hl.bind(mod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + P", hl.dsp.window.pseudo())
hl.bind(mod .. " + T", hl.dsp.layout("togglesplit"))

safe(mod .. " + F", function()
    return hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })
end)

-- Focus: vim keys and arrow keys.
local directions = {
    { key = "H", arrow = "left",  dir = "left"  },
    { key = "J", arrow = "down",  dir = "down"  },
    { key = "K", arrow = "up",    dir = "up"    },
    { key = "L", arrow = "right", dir = "right" },
}
for _, d in ipairs(directions) do
    hl.bind(mod .. " + " .. d.key,   hl.dsp.focus({ direction = d.dir }))
    hl.bind(mod .. " + " .. d.arrow, hl.dsp.focus({ direction = d.dir }))

    -- Move the window itself (arrow keys only: SUPER + SHIFT + L is "lock").
    safe(mod .. " + SHIFT + " .. d.arrow, function()
        return hl.dsp.window.move({ direction = d.dir })
    end)
end
