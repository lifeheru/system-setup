-- layouts.lua  -  how tiled windows are arranged.
-- The active layout is chosen in appearance.lua (general.layout).

-- dwindle: every new window splits the one you're on (the default).
-- https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/
hl.config({
    dwindle = {
        preserve_split = true,      -- keep the split direction when windows close
    },
})

-- master: one big window plus a stack.
-- https://wiki.hypr.land/Configuring/Layouts/Master-Layout/
hl.config({
    master = {
        new_status = "master",
    },
})

-- scrolling: windows in columns on an endless strip.
-- https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/
hl.config({
    scrolling = {
        fullscreen_on_one_column = true,
    },
})
