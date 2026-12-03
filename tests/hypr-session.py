#!/usr/bin/env python3
"""Run with python3 tests/hypr-session.py; no live desktop changes."""
import json
import os
from pathlib import Path
import shlex
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS = ROOT / "config/hypr/scripts"

with tempfile.TemporaryDirectory() as tmp:
    home = Path(tmp)
    (home / ".config/hypr").mkdir(parents=True)
    (home / ".config/hypr/scripts").symlink_to(SCRIPTS)
    cache = home / ".cache/hyprland"
    cache.mkdir(parents=True)
    (cache / "theme").write_text("light\n")
    (cache / "wallpaper.index").write_text("3\n")
    env = dict(os.environ, HOME=tmp, XDG_CONFIG_HOME=str(home / ".config"), XDG_CACHE_HOME=str(home / ".cache"))
    state = home / ".config/hyprland-session.json"

    def run(*cmd, check=True):
        result = subprocess.run(cmd, env=env, text=True, capture_output=True)
        if check and result.returncode:
            raise RuntimeError(f"{cmd[0]} failed ({result.returncode}):\n{result.stderr}")
        return result

    def set_pref(key, value):
        return run("bash", "-c", f'source {shlex.quote(str(SCRIPTS / "session.sh"))}; session_set "$1" "$2"', "test", key, value)

    # Render the actual Nix templates, including an unregistered second family.
    source = home / "theme-source"
    (source / "config").mkdir(parents=True)
    shutil.copy2(ROOT / "themes.nix", source / "themes.nix")
    shutil.copytree(ROOT / "config/themes", source / "config/themes")
    for app in ["hypr", "waybar", "rofi", "dunst", "wlogout"]:
        (source / "config" / app).symlink_to(ROOT / "config" / app)
    second = json.loads((source / "config/themes/coffee.json").read_text())
    for mode in ["dark", "light"]:
        second[mode]["colors"]["accent"] = "#123456"
        second[mode]["integrations"].pop("pi")  # New families get unique names automatically.
    (source / "config/themes/test.json").write_text(json.dumps(second))
    expr = f'''let
      f = builtins.getFlake {json.dumps("path:" + str(ROOT))};
      m = import {source}/themes.nix {{
        lib = f.inputs.nixpkgs.lib;
        config = {{ home.homeDirectory = {json.dumps(tmp)}; lib.file.mkOutOfStoreSymlink = p: p; }};
      }};
    in {{ xdg = m.xdg.configFile; pi = m.home.file; }}'''
    rendered = json.loads(run("nix", "--extra-experimental-features", "nix-command flakes", "eval", "--impure", "--json", "--expr", expr).stdout)
    for key, value in rendered["xdg"].items():
        if key.startswith("desktop-themes/"):
            target = home / ".config" / key
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(value["text"])
    for key, value in rendered["pi"].items():
        theme = json.loads(value["text"])
        assert key.endswith(theme["name"] + ".json")
        assert all(v.startswith("#") for v in theme["vars"].values())
    assert "rgba(123456ff)" in rendered["xdg"]["desktop-themes/test/dark/hypr.lua"]["text"]
    assert "#123456" in rendered["xdg"]["desktop-themes/test/light/rofi.rasi"]["text"]
    assert run("bash", str(SCRIPTS / "theme.sh"), "list").stdout.splitlines() == ["coffee", "test"]

    assert run("bash", str(SCRIPTS / "session.sh")).stdout.splitlines() == ["light", "warm", "false", "us,es", "pc105", "coffee"]
    assert json.loads(state.read_text())["wallpaper_index"] == 3
    data = json.loads(state.read_text())
    data.pop("theme_family")  # Existing session JSON needs no manual migration.
    data["future_preference"] = "preserved"
    state.write_text(json.dumps(data))
    set_pref("eyecare", "cool")
    set_pref("gamemode", "true")
    set_pref("keyboard_layout", "es,us")
    set_pref("keyboard_model", "pc105")
    assert run("bash", str(SCRIPTS / "theme.sh"), "family").stdout.strip() == "coffee"
    assert run("bash", "-c", f'source {shlex.quote(str(SCRIPTS / "session.sh"))}; session_get gamemode').stdout.strip() == "true"
    before = state.read_text()
    for family in ["../coffee", "missing"]:
        assert run("bash", str(SCRIPTS / "theme.sh"), "select", family, check=False).returncode != 0
        assert state.read_text() == before
    invalid = run("bash", "-c", f'source {shlex.quote(str(SCRIPTS / "session.sh"))}; session_set theme invalid', check=False)
    assert invalid.returncode != 0 and state.read_text() == before
    assert json.loads(before)["future_preference"] == "preserved"

    # Load the actual configuration against a tiny Hyprland API mock.
    lua = r'''
package.path = arg[1] .. "/config/hypr/?.lua;" .. package.path
local configs, binds, animations = {}, {}, {}
local submap = ""
local namespace
namespace = function()
    return setmetatable({}, { __index = function(t, k)
        local v = (k == "window" or k == "workspace" or k == "group") and namespace()
            or function(...) return { kind = k, args = {...} } end
        rawset(t, k, v); return v
    end })
end
hl = setmetatable({ dsp = namespace() }, { __index = function() return function() end end })
hl.config = function(c) configs[#configs + 1] = c end
hl.animation = function(a) animations[a.leaf] = a end
hl.bind = function(key, dispatcher, opts)
    key = submap .. ":" .. key:upper()
    assert(not binds[key] or (opts and opts.non_consuming), "Duplicate binding: " .. key)
    binds[key] = dispatcher
end
hl.define_submap = function(name, _, callback) submap = name; callback(); submap = "" end
dofile(arg[1] .. "/config/hypr/hyprland.lua")
local session = require("lua/session")
assert(session.theme == arg[2] and session.eyecare == arg[3])
assert(session.theme_family == (arg[5] or "coffee"))
assert(session.gamemode == (arg[4] == "true"))
assert(session.keyboard_layout == "es,us" and session.keyboard_model == "pc105")
local shader, gaming, keyboard = nil, false, false
for _, c in ipairs(configs) do
    if c.decoration and c.decoration.screen_shader then shader = c.decoration.screen_shader end
    if c.animations and c.animations.enabled == false then gaming = true end
    if c.input then
        assert(c.input.kb_layout == "es,us" and c.input.kb_model == "pc105")
        assert(c.input.kb_options == "caps:escape,lv3:ralt_switch")
        keyboard = true
    end
end
assert(keyboard)
assert(gaming == session.gamemode)
assert(shader == (session.eyecare == "off" and "" or os.getenv("HOME") .. "/.config/hypr/shaders/eyecare-" .. session.eyecare .. ".frag"))
assert(animations.borderangle.enabled == false)
'''
    subprocess.run(["lua", "-", str(ROOT), "light", "cool", "true"], input=lua, env=env, text=True, check=True)

    # Mock desktop commands so the real toggle scripts are safe to exercise.
    bin_dir = home / "bin"
    bin_dir.mkdir()
    for name in ["hyprctl", "gsettings", "pkill", "setsid", "notify-send"]:
        p = bin_dir / name
        p.write_text("#!/bin/sh\nexit 0\n")
        p.chmod(0o755)
    env["PATH"] = str(bin_dir) + os.pathsep + env["PATH"]
    run("bash", str(SCRIPTS / "theme.sh"), "dark")
    assert json.loads(state.read_text())["eyecare"] == "cool"
    assert json.loads(state.read_text())["gamemode"] is True
    assert (home / ".config/desktop-theme").resolve() == home / ".config/desktop-themes/coffee/dark"
    assert run("bash", str(SCRIPTS / "theme.sh"), "--self-test").stdout.strip() == "ok"

    # Neovim must ignore the stale light-mode cache and follow session JSON.
    nvim_check = home / "check-theme.lua"
    nvim_check.write_text(f'''
vim.opt.runtimepath:prepend({json.dumps(str(ROOT / "config/nvim"))})
vim.cmd.colorscheme("desktop")
assert(vim.o.background == arg[1])
assert(vim.api.nvim_get_hl(0, {{ name = "Normal" }}).bg == tonumber(arg[2], 16))
assert(vim.api.nvim_get_hl(0, {{ name = "FloatBorder" }}).fg == tonumber(arg[3], 16))
''')
    run("nvim", "--headless", "-u", "NONE", "-l", str(nvim_check), "dark", "19161a", "d98a54")
    signal_check = home / "check-signal.lua"
    reload_block = "local function apply_desktop_theme()" + (ROOT / "config/nvim/init.lua").read_text().split("local function apply_desktop_theme()", 1)[1]
    signal_check.write_text(nvim_check.read_text() + f'''
assert(loadstring({json.dumps(reload_block)}))()
local original = vim.fn.readfile({json.dumps(str(state))})
local next_state = vim.json.decode(table.concat(original, "\\n"))
next_state.theme_family, next_state.theme = "test", "light"
vim.fn.writefile({{ vim.json.encode(next_state) }}, {json.dumps(str(state))})
assert(vim.uv.kill(vim.fn.getpid(), "sigusr1"))
assert(vim.wait(2000, function()
  return vim.o.background == "light" and vim.api.nvim_get_hl(0, {{ name = "FloatBorder" }}).fg == 0x123456
end))
vim.fn.writefile(original, {json.dumps(str(state))})
''')
    run("nvim", "--headless", "-u", "NONE", "-l", str(signal_check), "dark", "19161a", "d98a54")
    run("bash", str(SCRIPTS / "theme.sh"), "select", "test", "light")
    assert json.loads(state.read_text())["theme_family"] == "test"
    assert (home / ".config/desktop-theme").resolve() == home / ".config/desktop-themes/test/light"
    run("nvim", "--headless", "-u", "NONE", "-l", str(nvim_check), "light", "e4dad0", "123456")
    subprocess.run(["lua", "-", str(ROOT), "light", "cool", "true", "test"], input=lua, env=env, text=True, check=True)
    run("bash", str(SCRIPTS / "theme.sh"), "toggle")
    assert json.loads(state.read_text())["theme_family"] == "test"
    assert json.loads(state.read_text())["theme"] == "dark"
    for app, flag, file in [("rofi", "-theme", "rofi.rasi"), ("wlogout", "-C", "wlogout.css"), ("hyprlock", "-c", "hyprlock.conf")]:
        launcher = bin_dir / app
        launcher.write_text('#!/bin/sh\nprintf "%s\\n" "$@"\n')
        launcher.chmod(0o755)
        assert run("bash", str(SCRIPTS / "theme.sh"), app, "--example").stdout.splitlines() == [flag, str(home / ".config/desktop-themes/test/dark" / file), "--example"]
    run("bash", str(SCRIPTS / "theme.sh"), "select", "coffee", "dark")
    run("bash", str(SCRIPTS / "eyecare.sh"), "off")
    run("bash", str(SCRIPTS / "gamemode.sh"))
    subprocess.run(["lua", "-", str(ROOT), "dark", "off", "false"], input=lua, env=env, text=True, check=True)

    # An absent active window must never reach grim.
    (bin_dir / "hyprctl").write_text('#!/bin/sh\nprintf "%s" "$WINDOW_JSON"\n')
    grim_log = home / "grim.log"
    (bin_dir / "grim").write_text('#!/bin/sh\necho capture >> "$HOME/grim.log"\ntouch "$3"\n')
    (bin_dir / "grim").chmod(0o755)
    (bin_dir / "wl-copy").write_text("#!/bin/sh\ncat >/dev/null\n")
    (bin_dir / "wl-copy").chmod(0o755)
    for window in ["{}", "null", '{"at":[0,0],"size":[0,10]}']:
        env["WINDOW_JSON"] = window
        assert run("bash", str(SCRIPTS / "screenshot.sh"), "window", check=False).returncode != 0
        assert not grim_log.exists()
    env["WINDOW_JSON"] = '{"at":[-100,20],"size":[800,600]}'
    run("bash", str(SCRIPTS / "screenshot.sh"), "window")
    assert grim_log.exists()

    state.write_text("not json")
    assert run("bash", str(SCRIPTS / "session.sh"), check=False).returncode != 0
    assert state.read_text() == "not json"

print("ok: generated palettes, family selection, Neovim sync, local state, reloads, bindings, and screenshot validation")
