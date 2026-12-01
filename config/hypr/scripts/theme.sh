#!/usr/bin/env bash
# Coffee light/dark theme switcher and launcher for Hyprland + Ghostty + Waybar + Rofi + Dunst + Wlogout + Hyprlock
# Usage: theme.sh [toggle|dark|light|apply|get|rofi|wlogout|hyprlock|--self-test]

set -euo pipefail

STATE_DIR="${XDG_CACHE_HOME:-${HOME}/.cache}/hyprland"
STATE_FILE="${STATE_DIR}/theme"
NOTIFY_ID=2596

get_mode() {
    local mode="dark"
    if [[ -f "${STATE_FILE}" ]]; then
        read -r mode < "${STATE_FILE}" || mode="dark"
    fi
    [[ "${mode}" == "light" ]] && echo "light" || echo "dark"
}

set_mode() {
    mkdir -p "${STATE_DIR}"
    printf '%s\n' "$1" > "${STATE_FILE}"
}

dunst_conf() {
    [[ "$1" == "light" ]] && echo "${HOME}/.config/dunst/dunstrc-light" || echo "${HOME}/.config/dunst/dunstrc"
}

wlogout_css() {
    [[ "$1" == "light" ]] && echo "${HOME}/.config/wlogout/style-light.css" || echo "${HOME}/.config/wlogout/style.css"
}

hyprlock_conf() {
    [[ "$1" == "light" ]] && echo "${HOME}/.config/hypr/hyprlock-light.conf" || echo "${HOME}/.config/hypr/hyprlock.conf"
}

set_json_field() {
    local file="$1" key="$2" val="$3"
    [[ -f "${file}" ]] && command -v jq >/dev/null 2>&1 || return 0
    local target tmp
    target="$(realpath "${file}")"
    tmp="$(mktemp "${target}.XXXXXX")"
    if jq --arg k "${key}" --arg v "${val}" '.[$k] = $v' "${target}" > "${tmp}"; then
        mv "${tmp}" "${target}"
    else
        rm -f "${tmp}"
    fi
}

apply_theme() {
    local mode="$1"
    local reload_hypr="${2:-yes}"
    local pi_theme vscode_theme

    # GTK + Ghostty (Ghostty auto-switches on color-scheme)
    if [[ "${mode}" == "light" ]]; then
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-light'
        gsettings set org.gnome.desktop.interface gtk-theme 'Breeze'
        pi_theme="bearded-coffee-light"
        vscode_theme="Bearded Theme Coffee Cream"
    else
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        gsettings set org.gnome.desktop.interface gtk-theme 'Breeze-Dark'
        pi_theme="bearded-coffee-night"
        vscode_theme="Bearded Theme Coffee"
    fi

    set_json_field "${HOME}/.pi/agent/settings.json" "theme" "${pi_theme}"
    set_json_field "${HOME}/.config/Code/User/settings.json" "workbench.colorTheme" "${vscode_theme}"

    # Neovim (live-reloads coffee dark/light via SIGUSR1)
    pkill -USR1 -x nvim 2>/dev/null || true

    # Waybar
    pkill -x waybar 2>/dev/null || true
    setsid -f waybar -s "${HOME}/.config/waybar/style-${mode}.css" >/dev/null 2>&1

    # Dunst
    pkill -x dunst 2>/dev/null || true
    setsid -f dunst -conf "$(dunst_conf "${mode}")" >/dev/null 2>&1

    if [[ "${reload_hypr}" == "yes" ]]; then
        hyprctl reload >/dev/null 2>&1 || true
        sleep 0.15
        local label="Coffee Dark"
        [[ "${mode}" == "light" ]] && label="Coffee Cream (Light)"
        notify-send -r "${NOTIFY_ID}" -a "Theme" -t 2000 "Theme" "${label}" || true
    fi
}

cmd="${1:-toggle}"
shift || true

case "${cmd}" in
    get)
        get_mode
        ;;
    dark|light)
        set_mode "${cmd}"
        apply_theme "${cmd}" yes
        ;;
    toggle)
        current="$(get_mode)"
        next="dark"
        [[ "${current}" == "dark" ]] && next="light"
        set_mode "${next}"
        apply_theme "${next}" yes
        ;;
    apply)
        mode="$(get_mode)"
        apply_theme "${mode}" no
        ;;
    rofi)
        mode="$(get_mode)"
        exec rofi -theme "coffee-${mode}" "$@"
        ;;
    wlogout)
        mode="$(get_mode)"
        exec wlogout -C "$(wlogout_css "${mode}")" "$@"
        ;;
    hyprlock)
        mode="$(get_mode)"
        exec hyprlock -c "$(hyprlock_conf "${mode}")" "$@"
        ;;
    --self-test)
        [[ "$(dunst_conf dark)" == */dunstrc ]]
        [[ "$(dunst_conf light)" == */dunstrc-light ]]
        [[ "$(wlogout_css dark)" == */style.css ]]
        [[ "$(wlogout_css light)" == */style-light.css ]]
        [[ "$(hyprlock_conf dark)" == */hyprlock.conf ]]
        [[ "$(hyprlock_conf light)" == */hyprlock-light.conf ]]
        echo "ok"
        ;;
    *)
        echo "Usage: $(basename "$0") [toggle|dark|light|apply|get|rofi|wlogout|hyprlock|--self-test]" >&2
        exit 1
        ;;
esac
