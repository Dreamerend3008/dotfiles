#!/usr/bin/env bash
# Machine-local preferences; never stored in the Home Manager-linked hypr directory.
set -euo pipefail

SESSION_FILE="${XDG_CONFIG_HOME:-${HOME}/.config}/hyprland-session.json"

session_init() (
    mkdir -p "$(dirname "${SESSION_FILE}")"
    umask 077
    exec 9>"${SESSION_FILE}.lock"
    flock 9
    if [[ ! -e "${SESSION_FILE}" ]]; then
        local theme="dark" index="-1" cache="${XDG_CACHE_HOME:-${HOME}/.cache}/hyprland"
        if [[ -f "${cache}/theme" ]]; then
            read -r theme < "${cache}/theme" || theme="dark"
        fi
        [[ "${theme}" == "light" ]] || theme="dark"
        if [[ -f "${cache}/wallpaper.index" ]]; then
            read -r index < "${cache}/wallpaper.index" || index="-1"
        fi
        [[ "${index}" =~ ^-?[0-9]+$ ]] || index="-1"
        local tmp
        tmp="$(mktemp "${SESSION_FILE}.XXXXXX")"
        trap 'rm -f "${tmp}"' EXIT
        jq -n --arg theme "${theme}" --argjson index "${index}" \
            '{theme: $theme, eyecare: "warm", gamemode: false, wallpaper_index: $index}' > "${tmp}"
        mv "${tmp}" "${SESSION_FILE}"
    fi
    jq -e 'type == "object"' "${SESSION_FILE}" >/dev/null
)

session_get() {
    session_init
    jq -r --arg key "$1" '.[$key] | if . == null then empty else . end' "${SESSION_FILE}"
}

session_set() (
    local key="$1" value="$2"
    case "${key}:${value}" in
        theme:dark|theme:light|eyecare:off|eyecare:warm|eyecare:warmer|eyecare:cool|gamemode:true|gamemode:false) ;;
        keyboard_layout:*) [[ "${value}" =~ ^[a-z][a-z0-9_]*(,[a-z][a-z0-9_]*)*$ ]] || return 1 ;;
        keyboard_model:*) [[ "${value}" =~ ^[a-zA-Z0-9_-]+$ ]] || return 1 ;;
        wallpaper_index:*) [[ "${value}" =~ ^[0-9]+$ ]] || return 1 ;;
        *) echo "Invalid session preference: ${key}:${value}" >&2; return 1 ;;
    esac
    session_init
    umask 077
    exec 9>"${SESSION_FILE}.lock"
    flock 9
    local tmp
    tmp="$(mktemp "${SESSION_FILE}.XXXXXX")"
    trap 'rm -f "${tmp}"' EXIT
    jq --arg key "${key}" --arg value "${value}" \
        '.[$key] = (if $key == "gamemode" then $value == "true" elif $key == "wallpaper_index" then $value | tonumber else $value end)' \
        "${SESSION_FILE}" > "${tmp}"
    mv "${tmp}" "${SESSION_FILE}"
)

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    case "${1:-get}" in
        get)
            session_init
            # ponytail: jq is already installed; no second JSON parser in Lua.
            jq -r '[.theme // "dark", .eyecare // "warm", .gamemode // false, .keyboard_layout // "us,es", .keyboard_model // "pc105"][]' "${SESSION_FILE}"
            ;;
        *) echo "Usage: session.sh [get]" >&2; exit 1 ;;
    esac
fi
