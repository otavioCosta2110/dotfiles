hl.plugin = "/usr/lib/libhy3.so"
-- Input
hl.config({
    input = {
        kb_layout    = "br",
        repeat_delay = 250,
        repeat_rate  = 35,
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
            tap_to_click   = true,
        },
    },
    general = {
        layout                = "hy3",
    },
    dwindle = {
        preserve_split = true,
    },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
    },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })


require("keybinds")
require("exec")
require("input")
require("monitors")
require("rules")
require("workspaces")

-- Ambxst
loadfile(os.getenv("HOME") .. "/.local/share/ambxst/hyprland.lua")()

-- OVERRIDES
-- Down here you can write or source anything that you want to override from Ambxst's settings.

