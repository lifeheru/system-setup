-- util.lua  -  tiny helpers shared by the keybind files.

local M = {}

M.mod = "SUPER"     -- the main modifier key (the Windows / Command key)

-- A bind that can't break the rest of the file. `make` is a FUNCTION that
-- returns the dispatcher, so if one doesn't exist in your Hyprland version
-- the error is caught here, printed to the log, and the other binds still load.
function M.safe(keys, make, opts)
    local ok, err = pcall(function() hl.bind(keys, make(), opts) end)
    if not ok then print("bind skipped (" .. keys .. "): " .. tostring(err)) end
end

return M
