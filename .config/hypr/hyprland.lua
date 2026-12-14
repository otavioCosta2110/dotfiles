-- Hyprland Lua config migrated from hyprland.conf + split configs
-- Original: hyprland.conf sourced exec.conf, input.conf, keybinds.conf, workspaces.conf, monitors.conf, rules.conf
-- See https://github.com/hyprwm/Hyprland/blob/main/example/hyprland.lua
-- and https://wiki.hypr.land/Configuring/Start/

-- Ecosystem
hl.config({
    ecosystem = {
        no_update_news = true,
    },
})

-- Split configs (migrated from .conf files)
require("lua.monitors")
require("lua.workspaces")
require("lua.input")
require("lua.exec")
require("lua.rules")
require("lua.keybinds")

-- General
hl.config({
    general = {
        gaps_in = 2.5,
        gaps_out = 5,
        border_size = 2,
        col = {
            active_border = "rgba(FFFFFF45)",
            inactive_border = "rgba(68686800)",
        },
        layout = "hy3",
    },
    dwindle = {
        -- pseudotile was deprecated/renamed in Hyprland 0.56; preserve_split remains
        preserve_split = true,
    },
    master = {
        new_on_top = false,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
        force_default_wallpaper = 0,
        -- vfr was deprecated in 0.56 (replaced by render settings)
    },
    decoration = {
        rounding = 10,
        blur = {
            enabled = true,
            size = 10,
            passes = 3,
            new_optimizations = true,
            ignore_opacity = true,
            xray = true,
        },
        shadow = {
            enabled = true,
            range = 5,
            scale = 0.5,
        },
    },
    -- plugin hy3 config: handled via hyprpm; kept as comment for reference
    -- plugin = {
    --     hy3 = {
    --         autotile = {
    --             enable = true,
    --         },
    --     },
    -- },
})

-- Animations
hl.config({
    animations = {
        enabled = true,
    },
})

-- Bezier curves (migrated from animations { bezier = ... })
hl.curve("wind",           { type = "bezier", points = { {0.05, 0.85}, {0.03, 0.97} } })
hl.curve("winIn",          { type = "bezier", points = { {0.07, 0.88}, {0.04, 0.99} } })
hl.curve("winOut",         { type = "bezier", points = { {0.20, -0.15}, {0, 1} } })
hl.curve("liner",          { type = "bezier", points = { {1, 1},       {1, 1} } })
hl.curve("md3_standard",   { type = "bezier", points = { {0.12, 0},    {0, 1} } })
hl.curve("md3_decel",      { type = "bezier", points = { {0.05, 0.80}, {0.10, 0.97} } })
hl.curve("md3_accel",      { type = "bezier", points = { {0.20, 0},    {0.80, 0.08} } })
hl.curve("overshot",       { type = "bezier", points = { {0.05, 0.85}, {0.07, 1.04} } })
hl.curve("crazyshot",      { type = "bezier", points = { {0.1, 1.22},  {0.68, 0.98} } })
hl.curve("hyprnostretch",  { type = "bezier", points = { {0.05, 0.82}, {0.03, 0.94} } })
hl.curve("menu_decel",     { type = "bezier", points = { {0.05, 0.82}, {0, 1} } })
hl.curve("menu_accel",     { type = "bezier", points = { {0.20, 0},    {0.82, 0.10} } })
hl.curve("easeInOutCirc",  { type = "bezier", points = { {0.78, 0},    {0.15, 1} } }) -- last definition wins (overwrites 0.75,0)
hl.curve("easeOutCirc",    { type = "bezier", points = { {0, 0.48},   {0.38, 1} } })
hl.curve("easeOutExpo",    { type = "bezier", points = { {0.10, 0.94}, {0.23, 0.98} } })
hl.curve("softAcDecel",    { type = "bezier", points = { {0.20, 0.20}, {0.15, 1} } })
hl.curve("md2",            { type = "bezier", points = { {0.30, 0},    {0.15, 1} } })
hl.curve("OutBack",        { type = "bezier", points = { {0.28, 1.40}, {0.58, 1} } })

-- Animations (migrated from animation = ...)
hl.animation({ leaf = "border",           enabled = true, speed = 1.6, bezier = "liner" })
hl.animation({ leaf = "borderangle",      enabled = true, speed = 82,  bezier = "liner", style = "loop" })
hl.animation({ leaf = "windowsIn",        enabled = true, speed = 3.2, bezier = "winIn", style = "slide" })
hl.animation({ leaf = "windowsOut",       enabled = true, speed = 2.8, bezier = "easeOutCirc" })
hl.animation({ leaf = "windowsMove",      enabled = true, speed = 3.0, bezier = "wind", style = "slide" })
hl.animation({ leaf = "fade",             enabled = true, speed = 1.8, bezier = "md3_decel" })
hl.animation({ leaf = "layersIn",         enabled = true, speed = 1.8, bezier = "menu_decel", style = "slide" })
hl.animation({ leaf = "layersOut",        enabled = true, speed = 1.5, bezier = "menu_accel" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true, speed = 1.6, bezier = "menu_decel" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true, speed = 1.8, bezier = "menu_accel" })
hl.animation({ leaf = "workspaces",       enabled = true, speed = 4.0, bezier = "menu_decel", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 2.3, bezier = "md3_decel", style = "slidefadevert 15%" })
-- Note: "windows" leaf in example maps to windowsIn/windowsOut/windowsMove, keep default for others.
