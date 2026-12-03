hl.on("hyprland.start", function()
    local cmds = {
        "dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP",
        "hyprctl setcursor Bibata-Modern-Ice 24",
        "gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'",
        "gsettings set org.gnome.desktop.interface cursor-size 24",
        "gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'",
        "gsettings set org.gnome.desktop.interface font-name 'Fira Sans 11'",
        os.getenv("HOME") .. "/.config/hypr/scripts/theme.sh apply",
        "hypridle",
        "hyprpaper",
        "wl-paste --type text --watch cliphist store",
        "wl-paste --type image --watch cliphist store",
        "nm-applet --indicator",
        "/usr/lib/polkit-kde-authentication-agent-1 || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1",
    }

    for _, cmd in ipairs(cmds) do
        hl.exec_cmd(cmd)
    end
end)
