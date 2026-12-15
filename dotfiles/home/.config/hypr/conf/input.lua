-- input.lua  -  keyboard, mouse, touchpad and touchpad gestures.

hl.config({
    input = {
        -- Keyboard
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        -- Pointer
        follow_mouse = 1,       -- the window under the pointer gets keyboard focus
        sensitivity  = 0,       -- -1.0 (slow) ... 1.0 (fast)

        touchpad = {
            natural_scroll       = true,   -- two fingers: content follows your fingers
            clickfinger_behavior = true,   -- click with 1 / 2 / 3 fingers = left / right / middle
            drag_lock            = false,
        },
    },
})

-- Touchpad gestures
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })  -- swipe between workspaces
hl.gesture({ fingers = 4, direction = "swipe",      action = "move" })       -- move the window under the pointer
