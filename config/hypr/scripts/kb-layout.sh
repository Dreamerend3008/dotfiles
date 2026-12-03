#!/usr/bin/env bash
# Windows-style keyboard layout switcher: immediately cycles layout and shows
# a coffee-themed Dunst menu highlighting the active layout (no arrows/Enter needed).
# Usage: kb-layout.sh [--self-test]

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
NOTIFY_ID=2597

layout_label() {
    case "$1" in
        us) echo "us — English (US)" ;;
        es) echo "es — Spanish" ;;
        latam) echo "latam — Spanish (Latin American)" ;;
        *)  echo "$1" ;;
    esac
}

find_active_index() {
    local active_keymap="$1"
    shift
    local codes=("$@")
    local i
    for i in "${!codes[@]}"; do
        case "${codes[$i]}:${active_keymap}" in
            us:*English*|us:*US*) echo "${i}"; return ;;
            es:*Spanish*|latam:*Spanish*) echo "${i}"; return ;;
        esac
    done
    echo 0
}

format_menu() {
    local selected="$1" accent="$2" muted="$3"
    shift 3
    local codes=("$@")
    local i label out=""
    for i in "${!codes[@]}"; do
        label="$(layout_label "${codes[$i]}")"
        if [[ "${i}" -eq "${selected}" ]]; then
            out+="<span foreground='${accent}'><b>▸ ${label}</b></span>"
        else
            out+="<span foreground='${muted}'>  ${label}</span>"
        fi
        (( i + 1 < ${#codes[@]} )) && out+=$'\n'
    done
    printf '%s' "${out}"
}

if [[ "${1:-}" == "--self-test" ]]; then
    [[ "$(find_active_index "English (US)" us es)" == "0" ]]
    [[ "$(find_active_index "Spanish" us es)" == "1" ]]
    [[ "$(find_active_index "Spanish (Latin American)" latam us)" == "0" ]]
    [[ "$(find_active_index "English (US)" latam us)" == "1" ]]
    menu_out="$(format_menu 1 "#d98a54" "#8b7c70" us es)"
    [[ "${menu_out}" == *"▸ es — Spanish"* ]]
    [[ "${menu_out}" == *"  us — English (US)"* ]]
    echo "ok"
    exit 0
fi

kb_json="$(hyprctl devices -j | jq -c '(.keyboards[] | select(.main == true)) // .keyboards[0]')"
layouts_csv="$(jq -r '.layout' <<< "${kb_json}")"
active_keymap="$(jq -r '.active_keymap' <<< "${kb_json}")"

IFS=',' read -r -a codes <<< "${layouts_csv}"
count="${#codes[@]}"
(( count > 0 )) || exit 1

active_idx="$(find_active_index "${active_keymap}" "${codes[@]}")"
next_idx=$(( (active_idx + 1) % count ))

hyprctl switchxkblayout all "${next_idx}" >/dev/null

mode="$("${SCRIPT_DIR}/theme.sh" get)"
if [[ "${mode}" == "light" ]]; then
    accent="#8c522c"
    muted="#6b5a4e"
else
    accent="#d98a54"
    muted="#8b7c70"
fi

body="$(format_menu "${next_idx}" "${accent}" "${muted}" "${codes[@]}")"
notify-send -r "${NOTIFY_ID}" -a "Keyboard" -t 1400 "Keyboard Layout" "${body}" || true
