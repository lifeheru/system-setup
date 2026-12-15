-- programs.lua  -  YOUR default apps, in one place.
-- Change a name here and every keybind that uses it follows.
-- (This file is not loaded by itself: the keybind files read it.)

return {
    terminal    = "foot",
    -- Brave, with the debugger banner suppressed (extensions like NoScript use
    -- the debugger API). The flag only takes effect on a fresh Brave start.
    browser     = "brave-browser --silent-debugger-extension-api",
    -- The QuickShell file manager (FilesWindow.qml). Super + E opens it; it is
    -- a layer-shell overlay, so there is no window for Hyprland to tile.
    fileManager = "qs ipc call files toggle",
    -- Screenshots use the island's own script (needs: grim, slurp, wl-clipboard, jq).
    capture     = "sh $HOME/.config/quickshell/tools/screenshot.sh",
    lock        = "hyprlock",
}
