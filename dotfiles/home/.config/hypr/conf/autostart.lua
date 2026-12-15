-- autostart.lua  -  what starts when you log in to Hyprland.
-- Order matters: the session environment first, then services, then the shell.

hl.on("hyprland.start", function()
    -- 1. Tell systemd and D-Bus about this Wayland session. Everything below
    --    needs it, so it goes first.
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")

    -- 2. Background services
    hl.exec_cmd("systemctl --user start hyprpolkitagent")                  -- password prompts for apps
    hl.exec_cmd("systemctl --user start hyprpaper")                        -- the wallpaper
    hl.exec_cmd("gnome-keyring-daemon --start --components=secrets")       -- saved passwords

    -- Notifications: handled by the island itself (Quickshell's
    -- NotificationServer). No separate daemon (mako) is started any more.

    -- 3. The shell: the island (Quickshell, ~/.config/quickshell)
    hl.exec_cmd("qs")

    -- 4. Clipboard history for the island. These remember everything you copy;
    --    the island only displays it. Needs: cliphist, wl-clipboard.
    hl.exec_cmd("wl-paste --type text  --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
