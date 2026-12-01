#!/usr/bin/env bash
# Interactive Rofi menu for switching Hyprland keyboard layouts
# Usage: kb-layout.sh [--self-test]

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
NOTIFY_ID=2597

layout_label() {
    case "$1" in
        us) echo "us — English (US)" ;;
        es) echo "es — Spanish" ;;
        *)  echo "$1" ;;
    esac
}

# Match Hyprland's active_keymap string to a layout code index
find_active_index() {
    local active_keymap="$1"
    shift
    local codes=("$@")
    local i
    for i in "${!codes[@]}"; do
        case "${codes[$i]}:${active_keymap}" in
            us:*English*|us:*US*) echo "${i}"; return ;;
            es:*Spanish*)         echo "${i}"; return ;;
        esac
    done
    echo 0
}

if [[ "${1:-}" == "--self-test" ]]; then
    [[ "$(find_active_index "English (US)" us es)" == "0" ]]
    [[ "$(find_active_index "Spanish" us es)" == "1" ]]
    [[ "$(layout_label us)" == "us — English (US)" ]]
    [[ "$(layout_label es)" == "es — Spanish" ]]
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

menu=""
for i in "${!codes[@]}"; do
    prefix="  "
    [[ "${i}" -eq "${active_idx}" ]] && prefix="● "
    menu+="${prefix}$(layout_label "${codes[$i]}")"$'\n'
done

choice="$(printf '%s' "${menu}" | "${SCRIPT_DIR}/theme.sh" rofi \
    -dmenu -i -p "Keyboard" \
    -selected-row "${next_idx}" \
    -format i \
    -theme-str "window { width: 320px; } listview { lines: ${count}; }")" || exit 0

[[ -n "${choice}" ]] || exit 0

hyprctl switchxkblayout all "${choice}" >/dev/null
notify-send -r "${NOTIFY_ID}" -a "Keyboard" -t 1500 \
    "Keyboard Layout" "$(layout_label "${codes[$choice]}")" || true
