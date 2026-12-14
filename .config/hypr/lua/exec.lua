-- Autostart migrated from exec.conf
-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

hl.on("hyprland.start", function()
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaybg -i ~/Pictures/wallpapers/cobra2.png -m fill")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("gammastep -l 29.1913:54.8656")
    hl.exec_cmd("swaync")
    hl.exec_cmd("hyprpm reload -n")

    -- Disabled autostarts (kept as comments for reference):
    -- hl.exec_cmd("DankMaterialShell")
    -- hl.exec_cmd("swww-daemon")
    -- hl.exec_cmd("swww img ~/Pictures/wallpapers/terra3.png --resize crop")
    -- hl.exec_cmd("hypridle")
    -- hl.exec_cmd("/home/otavio/.cargo/bin/sleepwatcher-rs & > ~/sleep.log")
    -- hl.exec_cmd("~/.local/scripts/workday.sh")
    -- hl.exec_cmd("swayosd-server &")
    -- hl.exec_cmd("syshud &")
    -- hl.exec_cmd("mako")
    -- hl.exec_cmd("autotiling")
    -- hl.exec_cmd("dms run")
    -- hl.exec_cmd([[echo "@define-color background rgba(0,0,0,0.78);" > ~/.config/waybar/waybar.css]])
    -- hl.exec_cmd("qs -p $noc")
end)
