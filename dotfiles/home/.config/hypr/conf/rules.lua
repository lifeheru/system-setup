-- rules.lua  -  rules for specific windows, layers and workspaces.
-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/

-- ---- Windows ----------------------------------------------------------------

-- Ignore "maximize" requests from apps (you'll probably like this).
hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix some dragging issues with XWayland.
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Hyprland's own "run" dialog: small, floating, bottom-left.
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },
    move  = "20 monitor_h-120",
    float = true,
})

-- ---- Layers (shell surfaces) ------------------------------------------------

-- The island animates itself with springs, so Hyprland's own fade is switched
-- off for it (otherwise the two animations fight).
hl.layer_rule({
    name    = "island-no-anim",
    match   = { namespace = "^island$" },
    no_anim = true,
})

-- The file manager fades its own backdrop and card, so Hyprland should not
-- add a second fade on open.
hl.layer_rule({
    name    = "files-no-anim",
    match   = { namespace = "^files$" },
    no_anim = true,
})

-- ---- Workspaces -------------------------------------------------------------
-- "Smart gaps": no gaps or borders when a workspace has a single window.
-- Remove the "--" in front of each line to turn it on.
--
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({ name = "no-gaps-wtv1", match = { float = false, workspace = "w[tv1]" }, border_size = 0, rounding = 0 })
-- hl.window_rule({ name = "no-gaps-f1",   match = { float = false, workspace = "f[1]"   }, border_size = 0, rounding = 0 })
