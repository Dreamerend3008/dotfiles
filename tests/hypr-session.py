#!/usr/bin/env python3
"""Run with python3 tests/hypr-session.py; no live desktop changes."""
import json
import os
from pathlib import Path
import shlex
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
        return subprocess.run(cmd, env=env, text=True, capture_output=True, check=check)

    def set_pref(key, value):
        return run("bash", "-c", f'source {shlex.quote(str(SCRIPTS / "session.sh"))}; session_set "$1" "$2"', "test", key, value)

    assert run("bash", str(SCRIPTS / "session.sh")).stdout.splitlines() == ["light", "warm", "false", "us,es", "pc105"]
    assert json.loads(state.read_text())["wallpaper_index"] == 3
    data = json.loads(state.read_text())
    data["future_preference"] = "preserved"
    state.write_text(json.dumps(data))
    set_pref("eyecare", "cool")
    set_pref("gamemode", "true")
    set_pref("keyboard_layout", "es,us")
    set_pref("keyboard_model", "pc105")
    before = state.read_text()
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

print("ok: local state, migration, toggles, reloads, bindings, and screenshot validation")
