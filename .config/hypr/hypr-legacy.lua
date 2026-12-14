-- Legacy hypr.conf migrated to Lua (reference, not auto-loaded)
-- This file is a standalone translation of ../hypr.conf (Sway-converted config).
-- It is NOT required by hyprland.lua; kept for historical reference.
-- To use it, change hyprland.lua's `layout = "hy3"` etc. or require this file.
-- See https://github.com/hyprwm/Hyprland/blob/main/example/hyprland.lua

-- Monitors (from hypr.conf)
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@100", position = "0x0",    scale = 1 })
hl.monitor({ output = "eDP-1",    mode = "1920x1080@60",  position = "1920x0", scale = 1 })

-- Autostart (from hypr.conf)
hl.on("hyprland.start", function()
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("~/.local/scripts/workday.sh")
    hl.exec_cmd("gammastep -l 29.1913:54.8656")
end)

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
        gaps_in               = 1,
        gaps_out              = 0,
        border_size           = 3,
        col = {
            active_border   = "rgb(d4be98)",
            inactive_border = "rgb(3C3836)",
        },
        layout                = "dwindle",
        cursor_inactive_timeout = 0,
    },
    dwindle = {
        pseudotile     = true, -- deprecated in 0.56, kept for reference
        preserve_split = true,
    },
    master = {
        new_status = "master", -- hypr.conf used new_is_master = true
    },
    gestures = {
        workspace_swipe = true,
    },
    misc = {
        disable_hyprland_logo    = true,
        disable_splash_rendering = true,
        force_default_wallpaper  = 0,
    },
})

-- Gestures (legacy hypr.conf used `gestures { workspace_swipe = true }`)
-- In Lua: hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

-- Keybinds and window/workspace rules from hypr.conf are largely duplicated in
-- lua/keybinds.lua, lua/workspaces.lua, and lua/rules.lua.
-- Refer to those files for the modern hy3-based translation.
-- Below is a minimal sample of legacy window rules:
--
-- hl.window_rule({ name = "float-debug", match = { title = ".*DEBUG.*" }, float = true })
-- hl.window_rule({ name = "float-pavu",  match = { class = "pavucontrol" }, float = true })
--
-- And workspace rules:
-- for i=1,5 do hl.workspace_rule({ workspace = tostring(i), monitor = "HDMI-A-1" }) end
-- for i=6,12 do hl.workspace_rule({ workspace = tostring(i), monitor = "eDP-1" }) end
