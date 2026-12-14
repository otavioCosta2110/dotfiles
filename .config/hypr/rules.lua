-- Window / Layer / Workspace rules migrated from rules.conf
-- See https://wiki.hypr.land/Configuring/Basics/Window-Rules/
--     https://wiki.hypr.land/Configuring/Basics/Workspace-Rules/
--     https://wiki.hypr.land/Configuring/Basics/Layer-Rules/

---------------- Layer rules ----------------
-- layerrule = blur on, match:namespace notifications
hl.layer_rule({
    name  = "blur-notifications",
    match = { namespace = "notifications" },
    blur  = true,
})

-- layerrule = ignore_alpha 1, match:namespace notifications
hl.layer_rule({
    name         = "ignore-alpha-notifications",
    match        = { namespace = "notifications" },
    ignore_alpha = 1,
})

-- layerrule = blur on, match:namespace waybar
hl.layer_rule({
    name  = "blur-waybar",
    match = { namespace = "waybar" },
    blur  = true,
})

-- setprop = no_shadow on, match:namespace waybar
-- NOTE: `no_shadow` is a window/ workspace property, not a layer effect.
-- In lua this is best expressed as a window rule matching waybar's namespace.
-- If verification fails, consider using a workspace rule or removing.
hl.window_rule({
    name      = "no-shadow-waybar",
    match     = { namespace = "waybar" },
    no_shadow = true,
})

-- setprop = no_shadow on, w[tv1]s[false]
-- Original selector `w[tv1]s[false]` = workspace with 1 window, special false, floating false
-- Approximated as: workspace = w[tv1], float = false
hl.window_rule({
    name      = "no-shadow-wtv1",
    match     = { workspace = "w[tv1]", float = false },
    no_shadow = true,
})

-- layerrule = blur on, match:namespace launcher
hl.layer_rule({
    name  = "blur-launcher",
    match = { namespace = "launcher" },
    blur  = true,
})

-- layerrule = ignore_alpha 1, match:namespace launcher
hl.layer_rule({
    name         = "ignore-alpha-launcher-1",
    match        = { namespace = "launcher" },
    ignore_alpha = 1,
})

-- layerrule = ignore_alpha 0.5, match:namespace launcher
hl.layer_rule({
    name         = "ignore-alpha-launcher-05",
    match        = { namespace = "launcher" },
    ignore_alpha = 0.5,
})

---------------- Window rules (smart gaps) ----------------
-- windowrule = border_size 0, match:float 0, match:workspace w[tv1]
hl.window_rule({
    name        = "no-border-wtv1",
    match       = { float = false, workspace = "w[tv1]" },
    border_size = 0,
})

-- windowrule = rounding 0, match:float 0, match:workspace w[tv1]
hl.window_rule({
    name     = "no-rounding-wtv1",
    match    = { float = false, workspace = "w[tv1]" },
    rounding = 0,
})

---------------- Workspace rule ----------------
-- workspace = w[tv1]s[false], gapsout:0, gapsin:0
hl.workspace_rule({
    workspace = "w[tv1]s[false]",
    gaps_out  = 0,
    gaps_in   = 0,
})

---------------- Window floating / fullscreen ----------------
-- windowrule = match:class kitty, float on
hl.window_rule({
    name  = "float-kitty",
    match = { class = "kitty" },
    float = true,
})

-- windowrule = match:title .*DEBUG.*, float on
hl.window_rule({
    name  = "float-debug",
    match = { title = ".*DEBUG.*" },
    float = true,
})

-- windowrule = match:class .*pavucontrol*., float on
hl.window_rule({
    name  = "float-pavucontrol",
    match = { class = ".*pavucontrol*." },
    float = true,
})

-- windowrule = match:class .*pavucontrol*., persistent_size on
hl.window_rule({
    name            = "persistent-pavucontrol",
    match           = { class = ".*pavucontrol*." },
    persistent_size = true,
})

-- windowrule = match:title .*calcurse*., float on
hl.window_rule({
    name  = "float-calcurse",
    match = { title = ".*calcurse*." },
    float = true,
})

-- windowrule = match:class com.gabm.satty, fullscreen on
hl.window_rule({
    name       = "fullscreen-satty",
    match      = { class = "com.gabm.satty" },
    fullscreen = true,
})
