-- misc.lua  -  small switches that don't belong anywhere else.

hl.config({
    misc = {
        -- 0 or 1 turns OFF Hyprland's built-in anime mascot wallpapers.
        -- (Your real wallpaper comes from hyprpaper, see hyprpaper.conf.)
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    layers = {
        -- A layer that opens over a fullscreen window (like the island) still shows.
        allow_new_top_layers_over_existing_fullscreen = true,
    },
})
