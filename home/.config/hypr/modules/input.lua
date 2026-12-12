-- ╭──────────────────────────────────────────────────────────────────────────╮
-- │                                                                          │
-- │   I N P U T                                                              │
-- │   keyboard, mouse and touchpad                                           │
-- │                                                                          │
-- │   renovatio                                      │
-- │                                                                          │
-- ╰──────────────────────────────────────────────────────────────────────────╯

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,  -- range -1.0 to 1.0; 0 means unmodified

        repeat_delay = 300,
        repeat_rate  = 40,

        touchpad = {
            natural_scroll = true,
            -- libinput's own rate. Chromium is corrected per window in
            -- windowrules.lua. Tune live with:
            --   hyprctl eval 'hl.config({ input = { touchpad = { scroll_factor = 0.8 } } })'
            scroll_factor  = 1.0,
        },

        accel_profile = "flat",
    },
})


-- ── CURSOR ──────────────────────────────────────────────────────────────────

hl.config({
    cursor = {
        -- Hide after 5 s idle rather than on key press, so the pointer does
        -- not vanish after every shortcut.
        inactive_timeout = 5,
    },
})

-- · three-finger horizontal swipe switches workspace
hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

-- · three-finger vertical swipe toggles fullscreen on the active window
hl.gesture({
    fingers   = 3,
    direction = "vertical",
    action    = "fullscreen",
})
