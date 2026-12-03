-- Preferences live outside ~/.config/hypr, which Home Manager owns.
local home = assert(os.getenv("HOME"))
local script = home .. "/.config/hypr/scripts/session.sh"
local quoted = "'" .. script:gsub("'", "'\\''") .. "'"
local pipe = assert(io.popen("bash " .. quoted .. " get", "r"))
local theme, eyecare, gamemode = pipe:read("*l"), pipe:read("*l"), pipe:read("*l")
local keyboard_layout, keyboard_model = pipe:read("*l"), pipe:read("*l")
local theme_family = pipe:read("*l")
-- Hyprland may reap the child before pclose; validate its output, not exit status.
pipe:close()
assert(theme == "dark" or theme == "light", "Invalid session theme")
assert(theme_family and theme_family:match("^[a-z][a-z0-9_-]*$"), "Invalid theme family")
assert(eyecare == "off" or eyecare == "warm" or eyecare == "warmer" or eyecare == "cool", "Invalid eye-care mode")
assert(gamemode == "true" or gamemode == "false", "Invalid game-mode state")

assert(keyboard_layout and keyboard_layout:match("^[%w_,]+$"), "Invalid keyboard layout")
assert(keyboard_model and keyboard_model:match("^[%w_-]+$"), "Invalid keyboard model")

local M = {
    theme = theme, theme_family = theme_family, eyecare = eyecare, gamemode = gamemode == "true",
    keyboard_layout = keyboard_layout, keyboard_model = keyboard_model,
}

function M.apply()
    local shader = ""
    if M.eyecare ~= "off" then
        shader = home .. "/.config/hypr/shaders/eyecare-" .. M.eyecare .. ".frag"
    end
    hl.config({ decoration = { screen_shader = shader } })
    if M.gamemode then
        hl.config({
            animations = { enabled = false },
            decoration = { shadow = { enabled = false }, blur = { enabled = false }, rounding = 0 },
            general = { gaps_in = 0, gaps_out = 0, border_size = 1 },
        })
    end
end

return M
