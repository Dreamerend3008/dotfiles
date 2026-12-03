#!/usr/bin/env bash
# Select a prepared palette; Home Manager generates app configs from config/themes/*.json.
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${SCRIPT_DIR}/session.sh"
CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
THEMES="${CONFIG_HOME}/desktop-themes"
NOTIFY_ID=2596

get_mode() { session_get theme; }
get_family() { session_get theme_family; }
theme_path() { printf '%s/%s/%s\n' "${THEMES}" "$1" "$2"; }

validate_theme() {
    [[ "$1" =~ ^[a-z][a-z0-9_-]*$ && ( "$2" == dark || "$2" == light ) ]] \
        && [[ -f "$(theme_path "$1" "$2")/integrations.json" ]] \
        || { echo "Unknown theme: $1/$2. Run home-manager switch after adding a palette." >&2; return 1; }
}

prepare_theme() (
    local family="$1" mode="$2" active="${CONFIG_HOME}/desktop-theme" tmp
    validate_theme "${family}" "${mode}"
    [[ ! -e "${active}" || -L "${active}" ]] || { echo "Refusing to replace ${active}" >&2; return 1; }
    tmp="$(mktemp -d "${CONFIG_HOME}/desktop-theme.XXXXXX")"
    trap 'rm -rf "${tmp}"' EXIT
    ln -s "$(theme_path "${family}" "${mode}")" "${tmp}/link"
    mv -Tf "${tmp}/link" "${active}"
)

set_json_field() {
    local file="$1" key="$2" val="$3"
    [[ -f "${file}" ]] || return 0
    local target tmp
    target="$(realpath "${file}")"
    tmp="$(mktemp "${target}.XXXXXX")"
    if jq --arg k "${key}" --arg v "${val}" '.[$k] = $v' "${target}" > "${tmp}"; then
        mv "${tmp}" "${target}"
    else
        rm -f "${tmp}"
        return 1
    fi
}

apply_theme() {
    local family="$1" mode="$2" reload_hypr="${3:-yes}" dir
    prepare_theme "${family}" "${mode}"
    dir="$(theme_path "${family}" "${mode}")"
    local gtk icons pi_theme vscode_theme
    gtk="$(jq -er '.gtk' "${dir}/integrations.json")"
    icons="$(jq -er '.icons' "${dir}/integrations.json")"
    pi_theme="$(jq -er '.pi' "${dir}/integrations.json")"
    vscode_theme="$(jq -er '.vscode' "${dir}/integrations.json")"

    gsettings set org.gnome.desktop.interface color-scheme "prefer-${mode}"
    gsettings set org.gnome.desktop.interface gtk-theme "${gtk}"
    gsettings set org.gnome.desktop.interface icon-theme "${icons}"
    set_json_field "${HOME}/.pi/agent/settings.json" theme "${pi_theme}"
    set_json_field "${CONFIG_HOME}/Code/User/settings.json" workbench.colorTheme "${vscode_theme}"

    # Ghostty >= 1.2 supports config reload via SIGUSR2 on Linux.
    pkill -USR2 -x ghostty 2>/dev/null || true
    pkill -USR1 -x nvim 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
    setsid -f waybar -s "${dir}/waybar.css" >/dev/null 2>&1
    pkill -x dunst 2>/dev/null || true
    setsid -f dunst -conf "${dir}/dunstrc" >/dev/null 2>&1

    if [[ "${reload_hypr}" == yes ]]; then
        hyprctl reload >/dev/null 2>&1 || true
        sleep 0.15
        notify-send -r "${NOTIFY_ID}" -a Theme -t 2000 Theme "${family} (${mode})" || true
    fi
}

cmd="${1:-toggle}"
shift || true
case "${cmd}" in
    get) get_mode ;;
    family) get_family ;;
    list)
        for dir in "${THEMES}"/*; do
            [[ -f "${dir}/dark/integrations.json" && -f "${dir}/light/integrations.json" ]] && basename "${dir}"
        done
        ;;
    dark|light|toggle|select)
        family="$(get_family)"
        mode="$(get_mode)"
        case "${cmd}" in
            dark|light) mode="${cmd}" ;;
            toggle) [[ "${mode}" == dark ]] && mode=light || mode=dark ;;
            select)
                [[ $# -ge 1 && $# -le 2 ]] || { echo "Usage: theme.sh select FAMILY [dark|light]" >&2; exit 1; }
                family="$1"
                mode="${2:-${mode}}"
                ;;
        esac
        validate_theme "${family}" "${mode}"
        session_set theme_family "${family}"
        session_set theme "${mode}"
        apply_theme "${family}" "${mode}"
        ;;
    prepare) prepare_theme "$(get_family)" "$(get_mode)" ;;
    apply) apply_theme "$(get_family)" "$(get_mode)" no ;;
    rofi|wlogout|hyprlock)
        family="$(get_family)"; mode="$(get_mode)"
        validate_theme "${family}" "${mode}"
        dir="$(theme_path "${family}" "${mode}")"
        case "${cmd}" in
            rofi) exec rofi -theme "${dir}/rofi.rasi" "$@" ;;
            wlogout) exec wlogout -C "${dir}/wlogout.css" "$@" ;;
            hyprlock) exec hyprlock -c "${dir}/hyprlock.conf" "$@" ;;
        esac
        ;;
    --self-test) validate_theme "$(get_family)" "$(get_mode)"; echo ok ;;
    *)
        echo "Usage: theme.sh [toggle|dark|light|select FAMILY [MODE]|list|family|get|apply|prepare|rofi|wlogout|hyprlock|--self-test]" >&2
        exit 1
        ;;
esac
