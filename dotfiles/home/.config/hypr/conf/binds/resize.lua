-- binds/resize.lua  -  keyboard resize mode.
--
--   ALT + R           enter resize mode
--   H J K L / arrows  grow or shrink the window (hold to repeat)
--   Escape / Return   leave resize mode

hl.bind("ALT + R", hl.dsp.submap("resize"))

hl.define_submap("resize", function()
    local step = 20
    local keys = {
        { "H", "left",  -step,  0 },
        { "L", "right",  step,  0 },
        { "K", "up",     0, -step },
        { "J", "down",   0,  step },
    }
    for _, k in ipairs(keys) do
        local grow = hl.dsp.window.resize({ x = k[3], y = k[4], relative = true })
        hl.bind(k[1], grow, { repeating = true })
        hl.bind(k[2], grow, { repeating = true })
    end

    hl.bind("escape", hl.dsp.submap("reset"))
    hl.bind("Return", hl.dsp.submap("reset"))
end)
