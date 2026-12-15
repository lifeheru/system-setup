-- monitors.lua  -  your screens.
-- Find names and modes with:   hyprctl monitors
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/

-- 1. The laptop's own screen.
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1200@60.01",
    position = "0x0",
    scale    = "1",
})

-- 2. Any OTHER monitor you plug in (HDMI, USB-C, DisplayPort): use its best
--    resolution and put it to the right of the laptop screen, automatically.
--    You don't need to know its name for this to work.
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = "1",
})

-- WANT A SPECIFIC LAYOUT? Find the monitor's name with `hyprctl monitors`, then
-- add a block like this ABOVE the "any other monitor" one:
--
-- hl.monitor({
--     output   = "HDMI-A-1",
--     mode     = "1920x1080@60",
--     position = "1920x0",       -- x = width of the laptop screen, y = 0 (same top edge)
--     scale    = "1",
-- })
--
-- Put it on the LEFT instead:     position = "-1920x0"
-- Put it ABOVE the laptop:        position = "0x-1080"
-- Show the same picture on both:  mirror = "eDP-1"   (inside the block)
