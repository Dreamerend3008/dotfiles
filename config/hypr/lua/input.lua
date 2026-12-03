local session = require("lua/session")

hl.config({
    input = {
        kb_layout = session.keyboard_layout,
        kb_model = session.keyboard_model,
        kb_options = "caps:escape,lv3:ralt_switch", -- Explicit AltGr across both layout groups.
        numlock_by_default = true,
        repeat_rate = 50,
        repeat_delay = 300,
        sensitivity = 0,
        accel_profile = "flat",
        force_no_accel = false,
        left_handed = false,
        scroll_method = "2fg",
        scroll_button = 0,
        natural_scroll = false,
        follow_mouse = 1,
        mouse_refocus = true,
        touchpad = {
            natural_scroll = true,
            disable_while_typing = true,
            tap_to_click = true,
            drag_lock = false,
            tap_and_drag = true,
            scroll_factor = 1.0,
            middle_button_emulation = false,
            clickfinger_behavior = false,
        },
    },
})
