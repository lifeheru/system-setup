-- env.lua  -  environment variables every program inherits.

-- Mouse cursor
hl.env("XCURSOR_SIZE",     "24")
hl.env("HYPRCURSOR_SIZE",  "24")
hl.env("XCURSOR_THEME",    "Adwaita")

-- Qt apps draw with the Wayland backend (same scaling and cursor as everything else).
hl.env("QT_QPA_PLATFORM", "wayland")

-- Qt 5/6 apps that still use a desktop platform theme pick up the GTK palette,
-- font and dark preference, so they match native GTK apps.
hl.env("QT_QPA_PLATFORMTHEME", "gtk3")
