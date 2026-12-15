-- hyprland.lua  -  the ONLY file Hyprland reads. It just loads the shelves.
--
-- Everything lives in conf/, one topic per file (see README.md for the map).
-- To change something, open the file named after it, you never need to
-- edit this one, except to add or remove a shelf.
--
-- Each shelf is loaded safely: if one file has a typo, the others still load
-- and you get a notification, instead of Hyprland starting with half a config.

local function shelf(name)
    local ok, err = pcall(require, name)
    if ok then return end

    local message = "Hyprland config: " .. name .. " failed: " .. tostring(err)
    print(message)
    -- Notification text: keep letters, digits, spaces and basic punctuation only.
    local safe = message:gsub("[^%w%s%.:,_/%-]", "")
    pcall(hl.exec_cmd, "notify-send -u critical 'Hyprland config error' '" .. safe .. "'")
end

-- ---- The machine -----------------------------------------------------------
shelf("conf.env")            -- environment variables (cursor, Qt)
shelf("conf.monitors")       -- screens
shelf("conf.input")          -- keyboard, touchpad, gestures

-- ---- Looks -----------------------------------------------------------------
shelf("conf.appearance")     -- gaps, borders, rounding, shadow, blur
shelf("conf.animations")     -- how things move
shelf("conf.layouts")        -- dwindle / master / scrolling

-- ---- Behaviour -------------------------------------------------------------
shelf("conf.misc")           -- small switches
shelf("conf.rules")          -- per-window and per-layer rules
shelf("conf.permissions")    -- security settings

-- ---- Keybinds (one file per kind) ------------------------------------------
shelf("conf.binds.apps")       -- terminal, browser, files, screenshot
shelf("conf.binds.shell")      -- the island: launcher, clipboard, recorder, ...
shelf("conf.binds.capture")    -- screenshots (no Print Screen key needed)
shelf("conf.binds.windows")    -- close, float, fullscreen, focus, move
shelf("conf.binds.workspaces") -- switch / send windows between workspaces
shelf("conf.binds.monitors")   -- focus / send windows to the other monitor
shelf("conf.binds.mouse")      -- drag, resize, scroll
shelf("conf.binds.resize")     -- keyboard resize mode (ALT + R)
shelf("conf.binds.media")      -- volume, brightness, playback keys
shelf("conf.binds.session")    -- lock, exit

-- ---- Last: what to start at login ----------------------------------------
shelf("conf.autostart")
