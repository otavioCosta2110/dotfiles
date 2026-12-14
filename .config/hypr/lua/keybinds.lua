-- Keybinds migrated from keybinds.conf
-- See https://wiki.hypr.land/Configuring/Basics/Binds/

local mod  = "SUPER"
local mod2 = "ALT"
local satty = 'satty -f - --initial-tool=arrow --copy-command=wl-copy --actions-on-escape="save-to-clipboard,exit" --brush-smooth-history-size=5 --disable-notifications'

---------------- Application keybinds ----------------
hl.bind(mod .. " + RETURN",           hl.dsp.exec_cmd("alacritty"))
hl.bind(mod .. " + KP_ENTER",         hl.dsp.exec_cmd("alacritty"))
hl.bind("CONTROL + ALT + T",          hl.dsp.exec_cmd("alacritty"))
hl.bind("CONTROL + ALT + RETURN",     hl.dsp.exec_cmd("alacritty"))
hl.bind(mod .. " + SHIFT + RETURN",   hl.dsp.exec_cmd('alacritty -e $SHELL -c "cd ~/dev && exec $SHELL"'))
hl.bind("SHIFT + ALT + RETURN",       hl.dsp.exec_cmd("alacritty"))
hl.bind("CONTROL + ALT + KP_ENTER",   hl.dsp.exec_cmd("alacritty"))

---------------- System applications ----------------
hl.bind(mod .. " + SHIFT + D",        hl.dsp.exec_cmd("dmenu_run -i -nb '#191919' -nf '#fea63c' -sb '#fea63c' -sf '#191919' -fn 'NotoMonoRegular:bold:pixelsize=14'"))
hl.bind(mod .. " + D",                hl.dsp.exec_cmd("fuzzel"))
hl.bind(mod .. " + SHIFT + F",        hl.dsp.exec_cmd("~/.local/scripts/fuzzel_fzf.sh"))
-- hl.bind(mod2 .. " + D",            hl.dsp.exec_cmd("vesktop"))
hl.bind(mod .. " + CONTROL + R",      hl.dsp.exec_cmd("/home/otavio/.local/scripts/recording.sh"))
hl.bind(mod .. " + V",                hl.dsp.exec_cmd("pkill fuzzel || cliphist list | fuzzel --dmenu | cliphist decode | wl-copy"))
hl.bind("CONTROL + SHIFT + ESCAPE",   hl.dsp.exec_cmd("alacritty -e btop"))
hl.bind("CONTROL + ALT + M",          hl.dsp.exec_cmd("xfce4-settings-manager"))
hl.bind("CONTROL + ALT + U",          hl.dsp.exec_cmd("pavucontrol"))
hl.bind(mod .. " + CONTROL + S",      hl.dsp.exec_cmd("spotify"))
hl.bind(mod .. " + W",                hl.dsp.exec_cmd("exo-open --launch webbrowser"))
hl.bind(mod .. " + E",                hl.dsp.exec_cmd("Thunar"))
hl.bind(mod .. " + O",                hl.dsp.exec_cmd('alacritty -e bash -c "/home/otavio/.local/scripts/run-old-game-launcher"'))
hl.bind(mod .. " + SHIFT + V",        hl.dsp.exec_cmd('alacritty -e "/home/otavio/.local/scripts/tmux-sessionizer.sh"'))

---------------- Screenshots ----------------
hl.bind(mod .. " + SHIFT + S",        hl.dsp.exec_cmd('grim -g "$(slurp)" -t png - | ' .. satty))

---------------- Window management ----------------
hl.bind(mod .. " + Q",                hl.dsp.window.close())
hl.bind(mod .. " + F",                hl.dsp.window.fullscreen())
hl.bind(mod .. " + SHIFT + SPACE",    hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SPACE",            hl.dsp.window.cycle_next())

---------------- Focus movement ----------------
hl.bind(mod .. " + H",                hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + J",                hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + K",                hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + L",                hl.dsp.focus({ direction = "right" }))
hl.bind(mod .. " + LEFT",             hl.dsp.focus({ direction = "left" }))
hl.bind(mod .. " + DOWN",             hl.dsp.focus({ direction = "down" }))
hl.bind(mod .. " + UP",               hl.dsp.focus({ direction = "up" }))
hl.bind(mod .. " + RIGHT",            hl.dsp.focus({ direction = "right" }))

---------------- Move windows ----------------
hl.bind(mod .. " + SHIFT + H",        hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + J",        hl.dsp.window.move({ direction = "down" }))
hl.bind(mod .. " + SHIFT + K",        hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + L",        hl.dsp.window.move({ direction = "right" }))
hl.bind(mod .. " + SHIFT + LEFT",     hl.dsp.window.move({ direction = "left" }))
hl.bind(mod .. " + SHIFT + DOWN",     hl.dsp.window.move({ direction = "down" }))
hl.bind(mod .. " + SHIFT + UP",       hl.dsp.window.move({ direction = "up" }))
hl.bind(mod .. " + SHIFT + RIGHT",    hl.dsp.window.move({ direction = "right" }))

---------------- Workspaces ----------------
for i = 1, 9 do
    hl.bind(mod .. " + " .. i,           hl.dsp.focus({ workspace = i }))
    hl.bind(mod .. " + SHIFT + " .. i,   hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + 0",                hl.dsp.focus({ workspace = 10 }))
hl.bind(mod .. " + MINUS",            hl.dsp.focus({ workspace = 11 }))
hl.bind(mod .. " + EQUAL",            hl.dsp.focus({ workspace = 12 }))
hl.bind(mod .. " + SHIFT + 0",        hl.dsp.window.move({ workspace = 10 }))
hl.bind(mod .. " + SHIFT + MINUS",    hl.dsp.window.move({ workspace = 11 }))
hl.bind(mod .. " + SHIFT + EQUAL",    hl.dsp.window.move({ workspace = 12 }))

---------------- Workspace navigation ----------------
hl.bind("ALT + TAB",                  hl.dsp.focus({ workspace = "e+1" }))
hl.bind("ALT + SHIFT + TAB",          hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mod .. " + TAB",              hl.dsp.focus({ workspace = "previous" }))

---------------- Layout controls ----------------
hl.bind(mod .. " + G",                hl.dsp.layout("orientationleft"))
hl.bind(mod .. " + S",                hl.dsp.layout("orientationtop"))
hl.bind(mod .. " + Z",                hl.dsp.layout("orientationcenter"))
hl.bind(mod .. " + SHIFT + E",        hl.dsp.layout("togglesplit"))

---------------- Resize mode (submap) ----------------
hl.bind(mod .. " + R",                hl.dsp.submap("resize"))

hl.define_submap("resize", function()
    -- binde = repeating resize binds (relative delta)
    hl.bind("H",      hl.dsp.window.resize({ x = -5,  y = 0,  relative = true }), { repeating = true })
    hl.bind("J",      hl.dsp.window.resize({ x = 0,   y = 5,  relative = true }), { repeating = true })
    hl.bind("K",      hl.dsp.window.resize({ x = 0,   y = -5, relative = true }), { repeating = true })
    hl.bind("L",      hl.dsp.window.resize({ x = 5,   y = 0,  relative = true }), { repeating = true })
    hl.bind("LEFT",   hl.dsp.window.resize({ x = -10, y = 0,  relative = true }), { repeating = true })
    hl.bind("DOWN",   hl.dsp.window.resize({ x = 0,   y = 10, relative = true }), { repeating = true })
    hl.bind("UP",     hl.dsp.window.resize({ x = 0,   y = -10,relative = true }), { repeating = true })
    hl.bind("RIGHT",  hl.dsp.window.resize({ x = 10,  y = 0,  relative = true }), { repeating = true })
    hl.bind("ESCAPE", hl.dsp.submap("reset"))
    hl.bind("RETURN", hl.dsp.submap("reset"))
end)

---------------- Border controls ----------------
hl.bind(mod .. " + SHIFT + B",        hl.dsp.exec_cmd("hyprctl keyword general:border_size 0"))
hl.bind(mod .. " + T",                hl.dsp.exec_cmd("hyprctl keyword general:border_size 3"))
hl.bind(mod .. " + Y",                hl.dsp.exec_cmd("hyprctl keyword general:border_size 3"))
hl.bind(mod .. " + U",                hl.dsp.exec_cmd("hyprctl keyword general:border_size 0"))

---------------- Media keys ----------------
hl.bind("XF86AudioRaiseVolume",       hl.dsp.exec_cmd("pamixer -i 5 --allow-boost --set-limit 100"))
hl.bind("XF86AudioLowerVolume",       hl.dsp.exec_cmd("pamixer -d 5"))
hl.bind("XF86AudioMute",              hl.dsp.exec_cmd("~/.local/scripts/toggle_mute.sh"))

hl.bind("XF86AudioPlay",              hl.dsp.exec_cmd("playerctl play-pause"))
hl.bind("XF86AudioNext",              hl.dsp.exec_cmd("playerctl next"))
hl.bind("XF86AudioPrev",              hl.dsp.exec_cmd("playerctl previous"))
hl.bind("XF86AudioStop",              hl.dsp.exec_cmd("playerctl stop"))

hl.bind("XF86MonBrightnessUp",        hl.dsp.exec_cmd("brightnessctl s +5%"))
hl.bind("XF86MonBrightnessDown",      hl.dsp.exec_cmd("brightnessctl s 5%-"))

---------------- Misc ----------------
hl.bind(mod .. " + T",                hl.dsp.exec_cmd([[notify-send "Window Info" "$(hyprctl activewindow -j | jq -r '"Class: \(.class)\nTitle: \(.title)\nWorkspace: \(.workspace.name)\nSize: \(.size[0])x\(.size[1])\nPosition: \(.at[0]),\(.at[1])"')"]]))

---------------- Mouse bindings ----------------
hl.bind(mod .. " + mouse:272",        hl.dsp.window.drag(),   { mouse = true })
hl.bind(mod .. " + mouse:273",        hl.dsp.window.resize(), { mouse = true })

---------------- Gamemode ----------------
hl.bind("WIN + F1",                   hl.dsp.exec_cmd("~/.config/hypr/gamemode.sh"))

-- Preserve commented volume script alternatives from original:
-- hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("~/.local/scripts/volume.sh --inc"), { locked = true, repeating = true })
-- hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("~/.local/scripts/volume.sh --dec"), { locked = true, repeating = true })
-- hl.bind("XF86AudioMute", hl.dsp.exec_cmd("~/.local/scripts/volume.sh --toggle"), { locked = true })
