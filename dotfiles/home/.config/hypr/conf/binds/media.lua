-- binds/media.lua  -  volume, brightness and music.
--
-- Two ways to do everything:
--  1. The keyboard's own media keys (laptops, full-size keyboards).
--  2. Letter keys that work on ANY keyboard, including a 60% one with no
--     media keys and no F-row. They use the bracket keys:
--
--        Super + ]  /  [             volume up / down
--        Super + \                   mute
--        Super + Shift + ]  /  [     brightness up / down
--        Super + Alt + ]  /  [       next / previous song
--        Super + Alt + \             play / pause
--
-- `locked` = also works when the screen is locked. `repeating` = hold to keep going.

local mod  = require("conf.binds.util").mod
local hold = { locked = true, repeating = true }
local once = { locked = true }

local vol_up    = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"
local vol_down  = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
local vol_mute  = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
local mic_mute  = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"
local bright_up   = "brightnessctl -e4 -n2 set 5%+"
local bright_down = "brightnessctl -e4 -n2 set 5%-"

-- ---- 1. Media keys --------------------------------------------------------
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(vol_up),      hold)
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(vol_down),    hold)
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(vol_mute),    hold)
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(mic_mute),    hold)
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(bright_up),   hold)
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(bright_down), hold)
hl.bind("XF86AudioNext",         hl.dsp.exec_cmd("playerctl next"),       once)
hl.bind("XF86AudioPause",        hl.dsp.exec_cmd("playerctl play-pause"), once)
hl.bind("XF86AudioPlay",         hl.dsp.exec_cmd("playerctl play-pause"), once)
hl.bind("XF86AudioPrev",         hl.dsp.exec_cmd("playerctl previous"),   once)

-- ---- 2. Letter keys (no Fn needed) ------------------------------------------
hl.bind(mod .. " + bracketright", hl.dsp.exec_cmd(vol_up),   hold)
hl.bind(mod .. " + bracketleft",  hl.dsp.exec_cmd(vol_down), hold)
hl.bind(mod .. " + backslash",    hl.dsp.exec_cmd(vol_mute), hold)

hl.bind(mod .. " + SHIFT + bracketright", hl.dsp.exec_cmd(bright_up),   hold)
hl.bind(mod .. " + SHIFT + bracketleft",  hl.dsp.exec_cmd(bright_down), hold)

hl.bind(mod .. " + ALT + bracketright", hl.dsp.exec_cmd("playerctl next"),       once)
hl.bind(mod .. " + ALT + bracketleft",  hl.dsp.exec_cmd("playerctl previous"),   once)
hl.bind(mod .. " + ALT + backslash",    hl.dsp.exec_cmd("playerctl play-pause"), once)
